<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ page import="java.sql.*" %>
<%@ page import="org.mindrot.jbcrypt.BCrypt" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%
    String contextPath = request.getContextPath();
    
    String errorMessage = null;
    String successMessage = null;
    String firstName = "";
    String lastName = "";
    String email = "";
    
    // Handle POST request (registration form submission)
    if ("POST".equalsIgnoreCase(request.getMethod())) {
        firstName = request.getParameter("firstName");
        lastName = request.getParameter("lastName");
        email = request.getParameter("email");
        String password = request.getParameter("password");
        String confirmPassword = request.getParameter("confirmPassword");
        
        // Validation
        if (firstName == null || firstName.trim().isEmpty()) {
            errorMessage = "First name is required";
        } else if (lastName == null || lastName.trim().isEmpty()) {
            errorMessage = "Last name is required";
        } else if (email == null || email.trim().isEmpty()) {
            errorMessage = "Email is required";
        } else if (!email.matches("^[A-Za-z0-9+_.-]+@(.+)$")) {
            errorMessage = "Invalid email format";
        } else if (password == null || password.length() < 6) {
            errorMessage = "Password must be at least 6 characters long";
        } else if (!password.equals(confirmPassword)) {
            errorMessage = "Passwords do not match";
        } else {
            Connection conn = null;
            PreparedStatement stmt = null;
            ResultSet rs = null;
            
            try {
                Class.forName("com.mysql.cj.jdbc.Driver");
                conn = DriverManager.getConnection(
                    "jdbc:mysql://localhost:3306/caffeine_craze?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC",
                    "root", ""
                );
                
                // Check if email already exists
                stmt = conn.prepareStatement("SELECT user_id FROM users WHERE email = ?");
                stmt.setString(1, email.trim());
                rs = stmt.executeQuery();
                
                if (rs.next()) {
                    errorMessage = "Email already registered";
                } else {
                    rs.close();
                    stmt.close();
                    
                    // Hash password using BCrypt
                    String passwordHash = BCrypt.hashpw(password, BCrypt.gensalt());
                    String displayName = firstName.trim() + " " + lastName.trim();
                    
                    // Insert new user
                    stmt = conn.prepareStatement(
                        "INSERT INTO users (email, password_hash, first_name, last_name, display_name) VALUES (?, ?, ?, ?, ?)",
                        Statement.RETURN_GENERATED_KEYS
                    );
                    stmt.setString(1, email.trim());
                    stmt.setString(2, passwordHash);
                    stmt.setString(3, firstName.trim());
                    stmt.setString(4, lastName.trim());
                    stmt.setString(5, displayName);
                    stmt.executeUpdate();
                    
                    // Get the generated user ID
                    rs = stmt.getGeneratedKeys();
                    if (rs.next()) {
                        int userId = rs.getInt(1);
                        
                        // Create user preferences
                        rs.close();
                        stmt.close();
                        stmt = conn.prepareStatement("INSERT INTO user_preferences (user_id) VALUES (?)");
                        stmt.setInt(1, userId);
                        stmt.executeUpdate();
                    }
                    
                    successMessage = "Registration successful! Redirecting to login page...";
                    response.setHeader("Refresh", "2;url=" + contextPath + "/auth/login.jsp");
                }
            } catch (Exception e) {
                e.printStackTrace();
                errorMessage = "Registration failed. Please try again.";
            } finally {
                if (rs != null) try { rs.close(); } catch (SQLException e) {}
                if (stmt != null) try { stmt.close(); } catch (SQLException e) {}
                if (conn != null) try { conn.close(); } catch (SQLException e) {}
            }
        }
    }
    
    // Set default values for form
    if (firstName == null) firstName = "";
    if (lastName == null) lastName = "";
    if (email == null) email = "";
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Register - Caffeine Craze</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://fonts.googleapis.com/css2?family=Dancing+Script:wght@400..700&family=Edu+AU+VIC+WA+NT+Hand:wght@400..700&display=swap" rel="stylesheet">
    <link href="<%= contextPath %>/css/login.css" rel="stylesheet">
</head>
<body>
    <jsp:include page="../includes/header.jsp" />
    
    <div class="container">
        <h1 class="heading fade-in">Create an Account</h1>
        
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
                    <%= successMessage %>
                </div>
            <% } else { %>
                <div class="login-form">
                    <form class="row g-3" method="post" action="<%= contextPath %>/auth/register.jsp">
                        <div class="col-md-6">
                            <label class="form-label">First Name</label>
                            <input type="text" class="form-control" name="firstName" value="<%= firstName %>" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label">Last Name</label>
                            <input type="text" class="form-control" name="lastName" value="<%= lastName %>" required>
                        </div>
                        <div class="col-12">
                            <label class="form-label">Email</label>
                            <input type="email" class="form-control" name="email" value="<%= email %>" required>
                        </div>
                        <div class="col-12">
                            <label class="form-label">Password</label>
                            <input type="password" class="form-control" name="password" required>
                            <small class="text-muted">Password must be at least 6 characters long</small>
                        </div>
                        <div class="col-12">
                            <label class="form-label">Confirm Password</label>
                            <input type="password" class="form-control" name="confirmPassword" required>
                        </div>
                        <div class="col-12 mt-4">
                            <button type="submit" class="login-button">Register</button>
                        </div>
                    </form>
                    
                    <div class="register-section mt-4">
                        <p>Already have an account? <a href="<%= contextPath %>/auth/login.jsp">Login here</a></p>
                    </div>
                </div>
            <% } %>
        </div>
    </div>
    
    <jsp:include page="../includes/footer.jsp" />
</body>
</html>
