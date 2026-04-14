<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ page import="java.sql.*" %>
<%@ page import="org.mindrot.jbcrypt.BCrypt" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%
    String contextPath = request.getContextPath();
    
    // Check if user is logged in
    Integer userId = (Integer) session.getAttribute("userId");
    if (userId == null) {
        response.sendRedirect(contextPath + "/auth/login.jsp");
        return;
    }
    
    // User data
    String firstName = "";
    String lastName = "";
    String displayName = "";
    String email = "";
    String phoneNumber = "";
    String createdAt = "";
    String initials = "";
    String passwordHash = "";
    
    // Address data
    String street = "";
    String city = "";
    String area = "";
    String state = "";
    String pinCode = "";
    String landmark = "";
    boolean hasAddress = false;
    
    // Preferences data
    boolean notifications = false;
    boolean marketing = false;
    boolean orderUpdates = false;
    boolean hasPreferences = false;
    
    // Messages
    String errorMessage = null;
    String successMessage = null;
    
    Connection conn = null;
    PreparedStatement stmt = null;
    ResultSet rs = null;
    
    try {
        Class.forName("com.mysql.cj.jdbc.Driver");
        conn = DriverManager.getConnection(
            "jdbc:mysql://localhost:3306/caffeine_craze?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC",
            "root", ""
        );
        
        // Handle form submissions
        if ("POST".equalsIgnoreCase(request.getMethod())) {
            String formType = request.getParameter("form_type");
            
            if ("personal".equals(formType)) {
                String newFirstName = request.getParameter("firstName");
                String newLastName = request.getParameter("lastName");
                String newPhoneNumber = request.getParameter("phoneNumber");
                
                if (newFirstName == null || newFirstName.trim().isEmpty()) {
                    errorMessage = "First name is required";
                } else if (newLastName == null || newLastName.trim().isEmpty()) {
                    errorMessage = "Last name is required";
                } else if (newPhoneNumber != null && !newPhoneNumber.isEmpty() && !newPhoneNumber.matches("^[0-9]{10}$")) {
                    errorMessage = "Phone number must be 10 digits";
                } else {
                    String newDisplayName = newFirstName.trim() + " " + newLastName.trim();
                    stmt = conn.prepareStatement(
                        "UPDATE users SET first_name = ?, last_name = ?, display_name = ?, phone_number = ?, last_updated = CURRENT_TIMESTAMP WHERE user_id = ?"
                    );
                    stmt.setString(1, newFirstName.trim());
                    stmt.setString(2, newLastName.trim());
                    stmt.setString(3, newDisplayName);
                    stmt.setString(4, newPhoneNumber);
                    stmt.setInt(5, userId);
                    stmt.executeUpdate();
                    stmt.close();
                    
                    session.setAttribute("displayName", newDisplayName);
                    successMessage = "Personal information updated successfully";
                }
            } else if ("address".equals(formType)) {
                String newStreet = request.getParameter("street");
                String newCity = request.getParameter("city");
                String newArea = request.getParameter("area");
                String newState = request.getParameter("state");
                String newPinCode = request.getParameter("pinCode");
                String newLandmark = request.getParameter("landmark");
                
                if (newPinCode != null && !newPinCode.isEmpty() && !newPinCode.matches("^[0-9]{6}$")) {
                    errorMessage = "PIN code must be 6 digits";
                } else {
                    // Check if address exists
                    stmt = conn.prepareStatement("SELECT address_id FROM user_addresses WHERE user_id = ? AND is_default = 1");
                    stmt.setInt(1, userId);
                    rs = stmt.executeQuery();
                    
                    if (rs.next()) {
                        rs.close();
                        stmt.close();
                        stmt = conn.prepareStatement(
                            "UPDATE user_addresses SET street = ?, city = ?, area = ?, state = ?, pin_code = ?, landmark = ? WHERE user_id = ? AND is_default = 1"
                        );
                    } else {
                        rs.close();
                        stmt.close();
                        stmt = conn.prepareStatement(
                            "INSERT INTO user_addresses (user_id, street, city, area, state, pin_code, landmark, is_default) VALUES (?, ?, ?, ?, ?, ?, ?, 1)"
                        );
                        stmt.setInt(1, userId);
                        stmt.setString(2, newStreet);
                        stmt.setString(3, newCity);
                        stmt.setString(4, newArea);
                        stmt.setString(5, newState);
                        stmt.setString(6, newPinCode);
                        stmt.setString(7, newLandmark);
                        stmt.executeUpdate();
                        stmt.close();
                        successMessage = "Address updated successfully";
                    }
                    
                    if (successMessage == null) {
                        stmt.setString(1, newStreet);
                        stmt.setString(2, newCity);
                        stmt.setString(3, newArea);
                        stmt.setString(4, newState);
                        stmt.setString(5, newPinCode);
                        stmt.setString(6, newLandmark);
                        stmt.setInt(7, userId);
                        stmt.executeUpdate();
                        stmt.close();
                        successMessage = "Address updated successfully";
                    }
                }
            } else if ("preferences".equals(formType)) {
                boolean newNotifications = request.getParameter("notifications") != null;
                boolean newMarketing = request.getParameter("marketing") != null;
                boolean newOrderUpdates = request.getParameter("orderUpdates") != null;
                
                stmt = conn.prepareStatement("SELECT pref_id FROM user_preferences WHERE user_id = ?");
                stmt.setInt(1, userId);
                rs = stmt.executeQuery();
                
                if (rs.next()) {
                    rs.close();
                    stmt.close();
                    stmt = conn.prepareStatement(
                        "UPDATE user_preferences SET notifications = ?, marketing = ?, order_updates = ? WHERE user_id = ?"
                    );
                    stmt.setBoolean(1, newNotifications);
                    stmt.setBoolean(2, newMarketing);
                    stmt.setBoolean(3, newOrderUpdates);
                    stmt.setInt(4, userId);
                } else {
                    rs.close();
                    stmt.close();
                    stmt = conn.prepareStatement(
                        "INSERT INTO user_preferences (user_id, notifications, marketing, order_updates) VALUES (?, ?, ?, ?)"
                    );
                    stmt.setInt(1, userId);
                    stmt.setBoolean(2, newNotifications);
                    stmt.setBoolean(3, newMarketing);
                    stmt.setBoolean(4, newOrderUpdates);
                }
                stmt.executeUpdate();
                stmt.close();
                successMessage = "Preferences updated successfully";
            } else if ("password".equals(formType)) {
                String currentPassword = request.getParameter("currentPassword");
                String newPassword = request.getParameter("newPassword");
                String confirmPassword = request.getParameter("confirmPassword");
                
                // Get current password hash first
                stmt = conn.prepareStatement("SELECT password_hash FROM users WHERE user_id = ?");
                stmt.setInt(1, userId);
                rs = stmt.executeQuery();
                if (rs.next()) {
                    passwordHash = rs.getString("password_hash");
                }
                rs.close();
                stmt.close();
                
                if (currentPassword == null || currentPassword.isEmpty()) {
                    errorMessage = "Current password is required";
                } else if (newPassword == null || newPassword.length() < 6) {
                    errorMessage = "New password must be at least 6 characters long";
                } else if (!newPassword.equals(confirmPassword)) {
                    errorMessage = "New passwords do not match";
                } else if (!BCrypt.checkpw(currentPassword, passwordHash)) {
                    errorMessage = "Current password is incorrect";
                } else {
                    String newPasswordHash = BCrypt.hashpw(newPassword, BCrypt.gensalt());
                    stmt = conn.prepareStatement(
                        "UPDATE users SET password_hash = ?, last_updated = CURRENT_TIMESTAMP WHERE user_id = ?"
                    );
                    stmt.setString(1, newPasswordHash);
                    stmt.setInt(2, userId);
                    stmt.executeUpdate();
                    stmt.close();
                    successMessage = "Password updated successfully";
                }
            }
        }
        
        // Load user data
        stmt = conn.prepareStatement("SELECT * FROM users WHERE user_id = ?");
        stmt.setInt(1, userId);
        rs = stmt.executeQuery();
        
        if (rs.next()) {
            firstName = rs.getString("first_name") != null ? rs.getString("first_name") : "";
            lastName = rs.getString("last_name") != null ? rs.getString("last_name") : "";
            displayName = rs.getString("display_name") != null ? rs.getString("display_name") : "";
            email = rs.getString("email") != null ? rs.getString("email") : "";
            phoneNumber = rs.getString("phone_number") != null ? rs.getString("phone_number") : "";
            createdAt = rs.getString("created_at");
            passwordHash = rs.getString("password_hash");
            
            String[] nameParts = displayName.split(" ");
            StringBuilder sb = new StringBuilder();
            for (String part : nameParts) {
                if (!part.isEmpty()) {
                    sb.append(Character.toUpperCase(part.charAt(0)));
                }
            }
            initials = sb.toString();
        }
        rs.close();
        stmt.close();
        
        // Load address
        stmt = conn.prepareStatement("SELECT * FROM user_addresses WHERE user_id = ? AND is_default = 1");
        stmt.setInt(1, userId);
        rs = stmt.executeQuery();
        
        if (rs.next()) {
            hasAddress = true;
            street = rs.getString("street") != null ? rs.getString("street") : "";
            city = rs.getString("city") != null ? rs.getString("city") : "";
            area = rs.getString("area") != null ? rs.getString("area") : "";
            state = rs.getString("state") != null ? rs.getString("state") : "";
            pinCode = rs.getString("pin_code") != null ? rs.getString("pin_code") : "";
            landmark = rs.getString("landmark") != null ? rs.getString("landmark") : "";
        }
        rs.close();
        stmt.close();
        
        // Load preferences
        stmt = conn.prepareStatement("SELECT * FROM user_preferences WHERE user_id = ?");
        stmt.setInt(1, userId);
        rs = stmt.executeQuery();
        
        if (rs.next()) {
            hasPreferences = true;
            notifications = rs.getBoolean("notifications");
            marketing = rs.getBoolean("marketing");
            orderUpdates = rs.getBoolean("order_updates");
        }
        
    } catch (Exception e) {
        e.printStackTrace();
        errorMessage = "An error occurred. Please try again.";
    } finally {
        if (rs != null) try { rs.close(); } catch (SQLException e) {}
        if (stmt != null) try { stmt.close(); } catch (SQLException e) {}
        if (conn != null) try { conn.close(); } catch (SQLException e) {}
    }
    
    // Format member since date
    String memberSince = "";
    try {
        java.text.SimpleDateFormat inputFormat = new java.text.SimpleDateFormat("yyyy-MM-dd HH:mm:ss");
        java.text.SimpleDateFormat outputFormat = new java.text.SimpleDateFormat("MMMM d, yyyy");
        java.util.Date date = inputFormat.parse(createdAt);
        memberSince = outputFormat.format(date);
    } catch (Exception e) {
        memberSince = createdAt;
    }
    
    // Indian states list
    String[] states = {
        "Andhra Pradesh", "Arunachal Pradesh", "Assam", "Bihar", "Chhattisgarh",
        "Goa", "Gujarat", "Haryana", "Himachal Pradesh", "Jharkhand",
        "Karnataka", "Kerala", "Madhya Pradesh", "Maharashtra", "Manipur",
        "Meghalaya", "Mizoram", "Nagaland", "Odisha", "Punjab",
        "Rajasthan", "Sikkim", "Tamil Nadu", "Telangana", "Tripura",
        "Uttar Pradesh", "Uttarakhand", "West Bengal", "Andaman and Nicobar Islands",
        "Chandigarh", "Dadra and Nagar Haveli and Daman and Diu",
        "Delhi", "Jammu and Kashmir", "Ladakh", "Lakshadweep", "Puducherry"
    };
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Edit Profile - Caffeine Craze</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://fonts.googleapis.com/css2?family=Dancing+Script:wght@400..700&family=Edu+AU+VIC+WA+NT+Hand:wght@400..700&display=swap" rel="stylesheet">
    <link href="<%= contextPath %>/css/login.css" rel="stylesheet">
    <link href="<%= contextPath %>/css/order-styles.css" rel="stylesheet">
    <style>
        .profile-section {
            background-color: rgb(254, 254, 254, 0.5);
            padding: 25px;
            border-radius: 10px;
            margin-bottom: 30px;
            box-shadow: 0 3px 15px rgba(0, 0, 0, 0.1);
        }
        
        .profile-header {
            display: flex;
            align-items: center;
            margin-bottom: 20px;
        }
        
        .profile-avatar {
            width: 80px;
            height: 80px;
            border-radius: 50%;
            background-color: #9c5a5a;
            color: white;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 36px;
            margin-right: 20px;
        }
        
        .profile-name {
            font-size: 24px;
            font-weight: bold;
            color: #333;
        }
        
        .profile-email {
            color: #666;
        }
        
        .profile-section h3 {
            color: #9c5a5a;
            margin-bottom: 15px;
            padding-bottom: 10px;
            border-bottom: 1px solid #eee;
        }
        
        .nav-tabs {
            border-bottom: 1px solid #9c5a5a;
            margin-bottom: 20px;
        }
        
        .nav-tabs .nav-link {
            color: #666;
            border: none;
            padding: 10px 20px;
            border-radius: 0;
        }
        
        .nav-tabs .nav-link.active {
            color: #9c5a5a;
            font-weight: bold;
            border-bottom: 3px solid #9c5a5a;
            background-color: transparent;
        }
        
        .form-section {
            margin-bottom: 30px;
        }
        
        .form-section-title {
            font-size: 18px;
            font-weight: bold;
            margin-bottom: 15px;
            color: #555;
        }
        
        .btn-save {
            background-color: #9c5a5a;
            color: white;
            border: none;
            padding: 10px 20px;
            border-radius: 5px;
            font-weight: bold;
        }
        
        .btn-save:hover {
            background-color: #8a4a4a;
            color: white;
        }
    </style>
</head>
<body>
    <jsp:include page="includes/header.jsp" />

    <div class="container">
        <h1 class="heading fade-in">Edit Profile</h1>
        
        <div class="form-container fade-in">
            <% if (errorMessage != null) { %>
                <div class="alert alert-danger">
                    <ul class="mb-0">
                        <li><%= errorMessage %></li>
                    </ul>
                </div>
            <% } %>
            
            <% if (successMessage != null) { %>
                <div class="alert alert-success">
                    <ul class="mb-0">
                        <li><%= successMessage %></li>
                    </ul>
                </div>
            <% } %>
            
            <div class="profile-section">
                <div class="profile-header">
                    <div class="profile-avatar">
                        <%= initials %>
                    </div>
                    <div>
                        <div class="profile-name"><%= displayName %></div>
                        <div class="profile-email"><%= email %></div>
                        <div class="mt-2">Member since: <%= memberSince %></div>
                    </div>
                </div>
                
                <ul class="nav nav-tabs" id="profileTabs" role="tablist">
                    <li class="nav-item" role="presentation">
                        <button class="nav-link active" id="personal-tab" data-bs-toggle="tab" data-bs-target="#personal-info" type="button" role="tab">Personal Info</button>
                    </li>
                    <li class="nav-item" role="presentation">
                        <button class="nav-link" id="address-tab" data-bs-toggle="tab" data-bs-target="#address-info" type="button" role="tab">Address</button>
                    </li>
                    <li class="nav-item" role="presentation">
                        <button class="nav-link" id="security-tab" data-bs-toggle="tab" data-bs-target="#security-info" type="button" role="tab">Security</button>
                    </li>
                    <li class="nav-item" role="presentation">
                        <button class="nav-link" id="preferences-tab" data-bs-toggle="tab" data-bs-target="#preferences-info" type="button" role="tab">Preferences</button>
                    </li>
                </ul>
                
                <div class="tab-content" id="profileTabsContent">
                    <!-- Personal Information Tab -->
                    <div class="tab-pane fade show active" id="personal-info" role="tabpanel" aria-labelledby="personal-tab">
                        <form id="personal-form" method="post" action="<%= contextPath %>/profile_edit.jsp">
                            <input type="hidden" name="form_type" value="personal">
                            <div class="row g-3">
                                <div class="col-md-6">
                                    <label class="form-label">First Name</label>
                                    <input type="text" class="form-control" id="personal-firstName" name="firstName" value="<%= firstName %>" required>
                                </div>
                                <div class="col-md-6">
                                    <label class="form-label">Last Name</label>
                                    <input type="text" class="form-control" id="personal-lastName" name="lastName" value="<%= lastName %>" required>
                                </div>
                                <div class="col-md-6">
                                    <label class="form-label">Email</label>
                                    <input type="email" class="form-control" id="personal-email" value="<%= email %>" readonly>
                                    <small class="text-muted">To change email, please contact support</small>
                                </div>
                                <div class="col-md-6">
                                    <label class="form-label">Phone Number</label>
                                    <input type="tel" class="form-control" id="personal-phone" name="phoneNumber" pattern="[0-9]{10}" value="<%= phoneNumber %>">
                                    <small class="text-muted">10-digit number without spaces or dashes</small>
                                </div>
                                <div class="col-12 mt-4">
                                    <button type="submit" class="btn btn-save">Save Changes</button>
                                </div>
                            </div>
                        </form>
                    </div>
                    
                    <!-- Address Tab -->
                    <div class="tab-pane fade" id="address-info" role="tabpanel" aria-labelledby="address-tab">
                        <form id="address-form" method="post" action="<%= contextPath %>/profile_edit.jsp">
                            <input type="hidden" name="form_type" value="address">
                            <div class="row g-3">
                                <div class="col-12">
                                    <label class="form-label">Street Address</label>
                                    <input type="text" class="form-control" id="address-street" name="street" value="<%= street %>">
                                </div>
                                <div class="col-md-6">
                                    <label class="form-label">City</label>
                                    <input type="text" class="form-control" id="address-city" name="city" value="<%= city %>">
                                </div>
                                <div class="col-md-6">
                                    <label class="form-label">Area/Locality</label>
                                    <input type="text" class="form-control" id="address-area" name="area" value="<%= area %>">
                                </div>
                                <div class="col-md-4">
                                    <label class="form-label">State</label>
                                    <select class="form-select" id="address-state" name="state">
                                        <option value="">Select State</option>
                                        <% for (String s : states) { %>
                                            <option value="<%= s %>" <%= s.equals(state) ? "selected" : "" %>><%= s %></option>
                                        <% } %>
                                    </select>
                                </div>
                                <div class="col-md-4">
                                    <label class="form-label">PIN Code</label>
                                    <input type="text" class="form-control" id="address-pinCode" name="pinCode" pattern="[0-9]{6}" value="<%= pinCode %>">
                                </div>
                                <div class="col-md-4">
                                    <label class="form-label">Country</label>
                                    <input type="text" class="form-control" id="address-country" name="country" value="India" readonly>
                                </div>
                                <div class="col-12">
                                    <label class="form-label">Landmark (Optional)</label>
                                    <input type="text" class="form-control" id="address-landmark" name="landmark" value="<%= landmark %>">
                                </div>
                                <div class="col-12 mt-4">
                                    <button type="submit" class="btn btn-save">Save Changes</button>
                                </div>
                            </div>
                        </form>
                    </div>
                    
                    <!-- Security Tab -->
                    <div class="tab-pane fade" id="security-info" role="tabpanel" aria-labelledby="security-tab">
                        <div class="form-section">
                            <div class="form-section-title">Change Password</div>
                            <form id="password-form" method="post" action="<%= contextPath %>/profile_edit.jsp">
                                <input type="hidden" name="form_type" value="password">
                                <div class="row g-3">
                                    <div class="col-md-4">
                                        <label class="form-label">Current Password</label>
                                        <input type="password" class="form-control" id="security-current-password" name="currentPassword" required>
                                    </div>
                                    <div class="col-md-4">
                                        <label class="form-label">New Password</label>
                                        <input type="password" class="form-control" id="security-new-password" name="newPassword" required minlength="6">
                                    </div>
                                    <div class="col-md-4">
                                        <label class="form-label">Confirm New Password</label>
                                        <input type="password" class="form-control" id="security-confirm-password" name="confirmPassword" required minlength="6">
                                    </div>
                                    <div class="col-12 mt-3">
                                        <button type="submit" class="btn btn-save">Update Password</button>
                                    </div>
                                </div>
                            </form>
                        </div>
                    </div>
                    
                    <!-- Preferences Tab -->
                    <div class="tab-pane fade" id="preferences-info" role="tabpanel" aria-labelledby="preferences-tab">
                        <form id="preferences-form" method="post" action="<%= contextPath %>/profile_edit.jsp">
                            <input type="hidden" name="form_type" value="preferences">
                            <div class="row g-3">
                                <div class="col-12">
                                    <div class="form-check form-switch">
                                        <input class="form-check-input" type="checkbox" id="pref-notifications" name="notifications" <%= notifications ? "checked" : "" %>>
                                        <label class="form-check-label" for="pref-notifications">Email Notifications</label>
                                        <div class="text-muted small">Receive notifications about your orders and account</div>
                                    </div>
                                </div>
                                <div class="col-12">
                                    <div class="form-check form-switch">
                                        <input class="form-check-input" type="checkbox" id="pref-marketing" name="marketing" <%= marketing ? "checked" : "" %>>
                                        <label class="form-check-label" for="pref-marketing">Marketing Emails</label>
                                        <div class="text-muted small">Receive promotional offers and updates</div>
                                    </div>
                                </div>
                                <div class="col-12">
                                    <div class="form-check form-switch">
                                        <input class="form-check-input" type="checkbox" id="pref-orderUpdates" name="orderUpdates" <%= orderUpdates ? "checked" : "" %>>
                                        <label class="form-check-label" for="pref-orderUpdates">Order Status Updates</label>
                                        <div class="text-muted small">Receive updates about your order status</div>
                                    </div>
                                </div>
                                <div class="col-12 mt-4">
                                    <button type="submit" class="btn btn-save">Save Preferences</button>
                                </div>
                            </div>
                        </form>
                    </div>
                </div>
                
                <div class="mt-4 text-center">
                    <a href="<%= contextPath %>/profile.jsp" class="btn btn-secondary">Back to Profile</a>
                </div>
            </div>
        </div>
    </div>

    <jsp:include page="includes/footer.jsp" />
</body>
</html>
