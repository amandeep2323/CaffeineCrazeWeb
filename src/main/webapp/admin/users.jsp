<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*" %>
<%@ page import="java.util.*" %>
<%@ page import="java.text.SimpleDateFormat" %>
<%@ page import="com.mycompany.caffeinecrazeweb.DBConnection" %>
<%@ page import="org.mindrot.jbcrypt.BCrypt" %>
<%
    String contextPath = request.getContextPath();
    
    // Check if user is admin
    Boolean isAdmin = (Boolean) session.getAttribute("isAdmin");
    if (isAdmin == null || !isAdmin) {
        response.sendRedirect(contextPath + "/auth/login.jsp");
        return;
    }
    
    String error = null;
    String success = null;
    
    // Get filter parameters
    String status = request.getParameter("status");
    status = (status != null) ? status.trim() : "";
    String searchParam = request.getParameter("search");
    searchParam = (searchParam != null) ? searchParam.trim() : "";
    
    // Pagination
    int currentPage = 1;
    String pageParam = request.getParameter("page");
    if (pageParam != null && !pageParam.isEmpty()) {
        try {
            currentPage = Integer.parseInt(pageParam);
        } catch (NumberFormatException e) {
            currentPage = 1;
        }
    }
    int perPage = 10;
    int offset = (currentPage - 1) * perPage;
    
    int totalUsers = 0;
    int totalPages = 0;
    List<Map<String, Object>> users = new ArrayList<>();
    
    Connection conn = null;
    PreparedStatement pstmt = null;
    ResultSet rs = null;
    
    try {
        conn = DBConnection.getConnection();
        
        // Handle POST requests
        if ("POST".equalsIgnoreCase(request.getMethod())) {
            // Update user status
            if (request.getParameter("update_status") != null) {
                int userId = Integer.parseInt(request.getParameter("user_id"));
                String newStatus = request.getParameter("account_status");
                
                pstmt = conn.prepareStatement("UPDATE users SET account_status = ? WHERE user_id = ?");
                pstmt.setString(1, newStatus);
                pstmt.setInt(2, userId);
                pstmt.executeUpdate();
                pstmt.close();
                
                response.sendRedirect(contextPath + "/admin/users.jsp?status=" + status + "&search=" + searchParam + "&page=" + currentPage + "&success=1");
                return;
            }
            
            // Reset user password
            if (request.getParameter("reset_password") != null) {
                int userId = Integer.parseInt(request.getParameter("user_id"));
                String newPassword = request.getParameter("new_password");
                String passwordHash = BCrypt.hashpw(newPassword, BCrypt.gensalt());
                
                pstmt = conn.prepareStatement("UPDATE users SET password_hash = ?, last_updated = CURRENT_TIMESTAMP WHERE user_id = ?");
                pstmt.setString(1, passwordHash);
                pstmt.setInt(2, userId);
                pstmt.executeUpdate();
                pstmt.close();
                
                response.sendRedirect(contextPath + "/admin/users.jsp?status=" + status + "&search=" + searchParam + "&page=" + currentPage + "&success=2");
                return;
            }
            
            // Update user details
            if (request.getParameter("update_user") != null) {
                int userId = Integer.parseInt(request.getParameter("user_id"));
                String firstName = request.getParameter("first_name");
                String lastName = request.getParameter("last_name");
                String emailAddr = request.getParameter("email");
                String phoneNumber = request.getParameter("phone_number");
                String displayName = firstName + " " + lastName;
                
                pstmt = conn.prepareStatement(
                    "UPDATE users SET first_name = ?, last_name = ?, display_name = ?, email = ?, phone_number = ?, last_updated = CURRENT_TIMESTAMP WHERE user_id = ?"
                );
                pstmt.setString(1, firstName);
                pstmt.setString(2, lastName);
                pstmt.setString(3, displayName);
                pstmt.setString(4, emailAddr);
                pstmt.setString(5, phoneNumber);
                pstmt.setInt(6, userId);
                pstmt.executeUpdate();
                pstmt.close();
                
                response.sendRedirect(contextPath + "/admin/users.jsp?status=" + status + "&search=" + searchParam + "&page=" + currentPage + "&success=3");
                return;
            }
        }
        
        // Success message from redirect
        String successParam = request.getParameter("success");
        if (successParam != null) {
            if ("1".equals(successParam)) {
                success = "User status updated successfully.";
            } else if ("2".equals(successParam)) {
                success = "User password reset successfully.";
            } else if ("3".equals(successParam)) {
                success = "User details updated successfully.";
            }
        }
        
        // Build count query
        StringBuilder countQueryBuilder = new StringBuilder("SELECT COUNT(*) as total FROM users WHERE 1=1");
        List<Object> params = new ArrayList<>();
        
        if (!status.isEmpty()) {
            countQueryBuilder.append(" AND account_status = ?");
            params.add(status);
        }
        
        if (!searchParam.isEmpty()) {
            countQueryBuilder.append(" AND (email LIKE ? OR display_name LIKE ? OR first_name LIKE ? OR last_name LIKE ?)");
            String searchLike = "%" + searchParam + "%";
            params.add(searchLike);
            params.add(searchLike);
            params.add(searchLike);
            params.add(searchLike);
        }
        
        // Get total count
        pstmt = conn.prepareStatement(countQueryBuilder.toString());
        for (int i = 0; i < params.size(); i++) {
            pstmt.setObject(i + 1, params.get(i));
        }
        rs = pstmt.executeQuery();
        if (rs.next()) {
            totalUsers = rs.getInt("total");
        }
        rs.close();
        pstmt.close();
        
        totalPages = (int) Math.ceil((double) totalUsers / perPage);
        
        // Build main query
        StringBuilder queryBuilder = new StringBuilder("SELECT * FROM users WHERE 1=1");
        if (!status.isEmpty()) {
            queryBuilder.append(" AND account_status = ?");
        }
        if (!searchParam.isEmpty()) {
            queryBuilder.append(" AND (email LIKE ? OR display_name LIKE ? OR first_name LIKE ? OR last_name LIKE ?)");
        }
        queryBuilder.append(" ORDER BY display_name ASC LIMIT ?, ?");
        
        pstmt = conn.prepareStatement(queryBuilder.toString());
        int paramIndex = 1;
        if (!status.isEmpty()) {
            pstmt.setString(paramIndex++, status);
        }
        if (!searchParam.isEmpty()) {
            String searchLike = "%" + searchParam + "%";
            pstmt.setString(paramIndex++, searchLike);
            pstmt.setString(paramIndex++, searchLike);
            pstmt.setString(paramIndex++, searchLike);
            pstmt.setString(paramIndex++, searchLike);
        }
        pstmt.setInt(paramIndex++, offset);
        pstmt.setInt(paramIndex++, perPage);
        
        rs = pstmt.executeQuery();
        while (rs.next()) {
            Map<String, Object> user = new HashMap<>();
            user.put("user_id", rs.getInt("user_id"));
            user.put("display_name", rs.getString("display_name"));
            user.put("first_name", rs.getString("first_name"));
            user.put("last_name", rs.getString("last_name"));
            user.put("email", rs.getString("email"));
            user.put("phone_number", rs.getString("phone_number"));
            user.put("account_status", rs.getString("account_status"));
            user.put("created_at", rs.getTimestamp("created_at"));
            user.put("last_login", rs.getTimestamp("last_login"));
            users.add(user);
        }
        rs.close();
        pstmt.close();
        
    } catch (SQLException e) {
        error = "An error occurred while loading users.";
        e.printStackTrace();
    } finally {
        if (rs != null) try { rs.close(); } catch (SQLException e) { }
        if (pstmt != null) try { pstmt.close(); } catch (SQLException e) { }
        if (conn != null) try { conn.close(); } catch (SQLException e) { }
    }
    
    SimpleDateFormat dateFormat = new SimpleDateFormat("MMM dd, yyyy");
    SimpleDateFormat dateTimeFormat = new SimpleDateFormat("MMM dd, yyyy HH:mm");
%>
<%!
    // Helper method to get badge color based on user status
    public String getUserStatusBadgeColor(String status) {
        if (status == null) return "secondary";
        switch (status.toLowerCase()) {
            case "active": return "success";
            case "inactive": return "warning";
            case "suspended": return "danger";
            default: return "secondary";
        }
    }
    
    // Helper method to capitalize first letter
    public String ucfirst(String str) {
        if (str == null || str.isEmpty()) return str;
        return str.substring(0, 1).toUpperCase() + str.substring(1).toLowerCase();
    }
    
    // Helper method to escape HTML
    public String escapeHtml(String str) {
        if (str == null) return "";
        return str.replace("&", "&amp;")
                  .replace("<", "&lt;")
                  .replace(">", "&gt;")
                  .replace("\"", "&quot;")
                  .replace("'", "&#39;");
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Manage Users - Caffeine Craze Admin</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.1/font/bootstrap-icons.css" rel="stylesheet">
    <link href="<%=contextPath%>/css/admin-style.css" rel="stylesheet">
</head>
<body>
    <jsp:include page="header.jsp" />
    
    <div class="container-fluid">
        <div class="row">
            <jsp:include page="sidebar.jsp" />
            
            <main class="col-md-9 ms-sm-auto col-lg-10 px-md-4 py-4">
                <div class="d-flex justify-content-between flex-wrap flex-md-nowrap align-items-center pt-3 pb-2 mb-3 border-bottom">
                    <h1 class="h2">Manage Users</h1>
                </div>
                
                <% if (error != null) { %>
                    <div class="alert alert-danger"><%= error %></div>
                <% } %>
                
                <% if (success != null) { %>
                    <div class="alert alert-success"><%= success %></div>
                <% } %>
                
                <!-- Filters -->
                <div class="card mb-4">
                    <div class="card-header">
                        <h5 class="card-title mb-0">Filter Users</h5>
                    </div>
                    <div class="card-body">
                        <form action="<%=contextPath%>/admin/users.jsp" method="get" class="row g-3">
                            <div class="col-md-4">
                                <label class="form-label">Account Status</label>
                                <select name="status" class="form-select">
                                    <option value="">All Statuses</option>
                                    <option value="active" <%= "active".equals(status) ? "selected" : "" %>>Active</option>
                                    <option value="inactive" <%= "inactive".equals(status) ? "selected" : "" %>>Inactive</option>
                                    <option value="suspended" <%= "suspended".equals(status) ? "selected" : "" %>>Suspended</option>
                                </select>
                            </div>
                            <div class="col-md-8">
                                <label class="form-label">Search</label>
                                <div class="input-group">
                                    <input type="text" name="search" class="form-control" placeholder="Name or Email" value="<%= escapeHtml(searchParam) %>">
                                    <button class="btn btn-primary" type="submit">
                                        <i class="bi bi-search"></i>
                                    </button>
                                </div>
                            </div>
                        </form>
                    </div>
                </div>
                
                <!-- Users Table -->
                <div class="card">
                    <div class="card-header">
                        <div class="d-flex justify-content-between align-items-center">
                            <h5 class="card-title mb-0">Users List</h5>
                            <span>Total: <%= totalUsers %> users</span>
                        </div>
                    </div>
                    <div class="card-body">
                        <div class="table-responsive">
                            <table class="table table-striped table-hover">
                                <thead>
                                    <tr>
                                        <th>ID</th>
                                        <th>Name</th>
                                        <th>Email</th>
                                        <th>Phone</th>
                                        <th>Status</th>
                                        <th>Registered</th>
                                        <th>Last Login</th>
                                        <th>Actions</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    <% if (users.isEmpty()) { %>
                                        <tr>
                                            <td colspan="8" class="text-center">No users found</td>
                                        </tr>
                                    <% } else { 
                                        for (Map<String, Object> user : users) {
                                            int userId = (Integer) user.get("user_id");
                                            String displayName = (String) user.get("display_name");
                                            String firstName = (String) user.get("first_name");
                                            String lastName = (String) user.get("last_name");
                                            String email = (String) user.get("email");
                                            String phoneNumber = (String) user.get("phone_number");
                                            String accountStatus = (String) user.get("account_status");
                                            java.sql.Timestamp createdAt = (java.sql.Timestamp) user.get("created_at");
                                            java.sql.Timestamp lastLogin = (java.sql.Timestamp) user.get("last_login");
                                    %>
                                            <tr>
                                                <td><%= userId %></td>
                                                <td><%= escapeHtml(displayName) %></td>
                                                <td><%= escapeHtml(email) %></td>
                                                <td><%= phoneNumber != null ? escapeHtml(phoneNumber) : "N/A" %></td>
                                                <td>
                                                    <span class="badge bg-<%= getUserStatusBadgeColor(accountStatus) %>">
                                                        <%= ucfirst(accountStatus) %>
                                                    </span>
                                                </td>
                                                <td><%= createdAt != null ? dateFormat.format(createdAt) : "N/A" %></td>
                                                <td>
                                                    <%= lastLogin != null ? dateTimeFormat.format(lastLogin) : "Never" %>
                                                </td>
                                                <td>
                                                    <div class="dropdown">
                                                        <button class="btn btn-sm btn-secondary dropdown-toggle" type="button" id="dropdownMenuButton<%= userId %>" data-bs-toggle="dropdown" aria-expanded="false">
                                                            Actions
                                                        </button>
                                                        <ul class="dropdown-menu" aria-labelledby="dropdownMenuButton<%= userId %>">
                                                            <li>
                                                                <button class="dropdown-item view-user" data-bs-toggle="modal" data-bs-target="#viewUserModal" data-user-id="<%= userId %>">
                                                                    <i class="bi bi-eye me-2"></i> View Details
                                                                </button>
                                                            </li>
                                                            <li>
                                                                <button class="dropdown-item edit-user" data-bs-toggle="modal" data-bs-target="#editUserModal" 
                                                                    data-user-id="<%= userId %>"
                                                                    data-first-name="<%= escapeHtml(firstName) %>"
                                                                    data-last-name="<%= escapeHtml(lastName) %>"
                                                                    data-email="<%= escapeHtml(email) %>"
                                                                    data-phone="<%= escapeHtml(phoneNumber != null ? phoneNumber : "") %>">
                                                                    <i class="bi bi-pencil me-2"></i> Edit User
                                                                </button>
                                                            </li>
                                                            <li>
                                                                <button class="dropdown-item reset-password" data-bs-toggle="modal" data-bs-target="#resetPasswordModal" data-user-id="<%= userId %>" data-name="<%= escapeHtml(displayName) %>">
                                                                    <i class="bi bi-key me-2"></i> Reset Password
                                                                </button>
                                                            </li>
                                                            <li><hr class="dropdown-divider"></li>
                                                            <li>
                                                                <button class="dropdown-item change-status" data-bs-toggle="modal" data-bs-target="#changeStatusModal" 
                                                                    data-user-id="<%= userId %>"
                                                                    data-name="<%= escapeHtml(displayName) %>"
                                                                    data-status="<%= accountStatus %>">
                                                                    <i class="bi bi-toggle-on me-2"></i> Change Status
                                                                </button>
                                                            </li>
                                                        </ul>
                                                    </div>
                                                </td>
                                            </tr>
                                    <% 
                                        }
                                    } 
                                    %>
                                </tbody>
                            </table>
                        </div>
                        
                        <!-- Pagination -->
                        <% if (totalPages > 1) { %>
                            <nav aria-label="Page navigation" class="mt-4">
                                <ul class="pagination justify-content-center">
                                    <li class="page-item <%= currentPage <= 1 ? "disabled" : "" %>">
                                        <a class="page-link" href="<%=contextPath%>/admin/users.jsp?status=<%= status %>&search=<%= searchParam %>&page=<%= currentPage - 1 %>">Previous</a>
                                    </li>
                                    
                                    <% for (int i = 1; i <= totalPages; i++) { %>
                                        <li class="page-item <%= i == currentPage ? "active" : "" %>">
                                            <a class="page-link" href="<%=contextPath%>/admin/users.jsp?status=<%= status %>&search=<%= searchParam %>&page=<%= i %>"><%= i %></a>
                                        </li>
                                    <% } %>
                                    
                                    <li class="page-item <%= currentPage >= totalPages ? "disabled" : "" %>">
                                        <a class="page-link" href="<%=contextPath%>/admin/users.jsp?status=<%= status %>&search=<%= searchParam %>&page=<%= currentPage + 1 %>">Next</a>
                                    </li>
                                </ul>
                            </nav>
                        <% } %>
                    </div>
                </div>
            </main>
        </div>
    </div>
    
    <!-- View User Modal -->
    <div class="modal fade" id="viewUserModal" tabindex="-1" aria-labelledby="viewUserModalLabel" aria-hidden="true">
        <div class="modal-dialog modal-lg">
            <div class="modal-content">
                <div class="modal-header">
                    <h5 class="modal-title" id="viewUserModalLabel">User Details</h5>
                    <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
                </div>
                <div class="modal-body">
                    <div id="userDetails">Loading...</div>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Close</button>
                </div>
            </div>
        </div>
    </div>
    
    <!-- Edit User Modal -->
    <div class="modal fade" id="editUserModal" tabindex="-1" aria-labelledby="editUserModalLabel" aria-hidden="true">
        <div class="modal-dialog">
            <div class="modal-content">
                <div class="modal-header">
                    <h5 class="modal-title" id="editUserModalLabel">Edit User</h5>
                    <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
                </div>
                <form method="post" action="<%=contextPath%>/admin/users.jsp">
                    <div class="modal-body">
                        <input type="hidden" name="user_id" id="edit-user-id">
                        <input type="hidden" name="update_user" value="1">
                        
                        <div class="row mb-3">
                            <div class="col-md-6">
                                <label class="form-label">First Name</label>
                                <input type="text" name="first_name" id="edit-first-name" class="form-control" required>
                            </div>
                            <div class="col-md-6">
                                <label class="form-label">Last Name</label>
                                <input type="text" name="last_name" id="edit-last-name" class="form-control" required>
                            </div>
                        </div>
                        
                        <div class="mb-3">
                            <label class="form-label">Email</label>
                            <input type="email" name="email" id="edit-email" class="form-control" required>
                        </div>
                        
                        <div class="mb-3">
                            <label class="form-label">Phone Number</label>
                            <input type="text" name="phone_number" id="edit-phone" class="form-control" pattern="[0-9]{10}">
                            <small class="text-muted">10-digit number without spaces or dashes</small>
                        </div>
                    </div>
                    <div class="modal-footer">
                        <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Cancel</button>
                        <button type="submit" class="btn btn-primary">Save Changes</button>
                    </div>
                </form>
            </div>
        </div>
    </div>
    
    <!-- Reset Password Modal -->
    <div class="modal fade" id="resetPasswordModal" tabindex="-1" aria-labelledby="resetPasswordModalLabel" aria-hidden="true">
        <div class="modal-dialog">
            <div class="modal-content">
                <div class="modal-header">
                    <h5 class="modal-title" id="resetPasswordModalLabel">Reset User Password</h5>
                    <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
                </div>
                <form method="post" action="<%=contextPath%>/admin/users.jsp">
                    <div class="modal-body">
                        <input type="hidden" name="user_id" id="reset-user-id">
                        <input type="hidden" name="reset_password" value="1">
                        
                        <p>You are about to reset the password for <span id="reset-user-name" class="fw-bold"></span>.</p>
                        
                        <div class="mb-3">
                            <label class="form-label">New Password</label>
                            <input type="text" name="new_password" id="new-password" class="form-control" required minlength="6">
                            <small class="text-muted">Minimum 6 characters</small>
                        </div>
                        
                        <div class="mb-3">
                            <button type="button" class="btn btn-sm btn-outline-secondary" id="generate-password">Generate Password</button>
                        </div>
                    </div>
                    <div class="modal-footer">
                        <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Cancel</button>
                        <button type="submit" class="btn btn-primary">Reset Password</button>
                    </div>
                </form>
            </div>
        </div>
    </div>
    
    <!-- Change Status Modal -->
    <div class="modal fade" id="changeStatusModal" tabindex="-1" aria-labelledby="changeStatusModalLabel" aria-hidden="true">
        <div class="modal-dialog">
            <div class="modal-content">
                <div class="modal-header">
                    <h5 class="modal-title" id="changeStatusModalLabel">Change User Status</h5>
                    <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
                </div>
                <form method="post" action="<%=contextPath%>/admin/users.jsp">
                    <div class="modal-body">
                        <input type="hidden" name="user_id" id="status-user-id">
                        <input type="hidden" name="update_status" value="1">
                        
                        <p>You are changing the status for <span id="status-user-name" class="fw-bold"></span>.</p>
                        
                        <div class="mb-3">
                            <label class="form-label">Account Status</label>
                            <select name="account_status" id="account-status" class="form-select" required>
                                <option value="active">Active</option>
                                <option value="inactive">Inactive</option>
                                <option value="suspended">Suspended</option>
                            </select>
                        </div>
                    </div>
                    <div class="modal-footer">
                        <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Cancel</button>
                        <button type="submit" class="btn btn-primary">Update Status</button>
                    </div>
                </form>
            </div>
        </div>
    </div>
    
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
    <script>
        document.addEventListener('DOMContentLoaded', function() {
            // View User Details
            const viewButtons = document.querySelectorAll('.view-user');
            viewButtons.forEach(button => {
                button.addEventListener('click', function() {
                    const userId = this.getAttribute('data-user-id');
                    const userDetails = document.getElementById('userDetails');
                    userDetails.innerHTML = 'Loading...';
                    
                    // Fetch user details via AJAX
                    fetch(`<%=contextPath%>/admin/get_user_details.jsp?user_id=${userId}`)
                        .then(response => response.text())
                        .then(data => {
                            userDetails.innerHTML = data;
                        })
                        .catch(error => {
                            userDetails.innerHTML = 'Error loading user details.';
                            console.error('Error:', error);
                        });
                });
            });
            
            // Edit User
            const editButtons = document.querySelectorAll('.edit-user');
            editButtons.forEach(button => {
                button.addEventListener('click', function() {
                    const userId = this.getAttribute('data-user-id');
                    const firstName = this.getAttribute('data-first-name');
                    const lastName = this.getAttribute('data-last-name');
                    const email = this.getAttribute('data-email');
                    const phone = this.getAttribute('data-phone');
                    
                    document.getElementById('edit-user-id').value = userId;
                    document.getElementById('edit-first-name').value = firstName;
                    document.getElementById('edit-last-name').value = lastName;
                    document.getElementById('edit-email').value = email;
                    document.getElementById('edit-phone').value = phone;
                    
                    document.getElementById('editUserModalLabel').textContent = `Edit User: ${firstName} ${lastName}`;
                });
            });
            
            // Reset Password
            const resetButtons = document.querySelectorAll('.reset-password');
            resetButtons.forEach(button => {
                button.addEventListener('click', function() {
                    const userId = this.getAttribute('data-user-id');
                    const userName = this.getAttribute('data-name');
                    
                    document.getElementById('reset-user-id').value = userId;
                    document.getElementById('reset-user-name').textContent = userName;
                });
            });
            
            // Generate Random Password
            document.getElementById('generate-password').addEventListener('click', function() {
                const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!@#$%^&*';
                let password = '';
                for (let i = 0; i < 10; i++) {
                    password += chars.charAt(Math.floor(Math.random() * chars.length));
                }
                document.getElementById('new-password').value = password;
            });
            
            // Change Status
            const statusButtons = document.querySelectorAll('.change-status');
            statusButtons.forEach(button => {
                button.addEventListener('click', function() {
                    const userId = this.getAttribute('data-user-id');
                    const userName = this.getAttribute('data-name');
                    const status = this.getAttribute('data-status');
                    
                    document.getElementById('status-user-id').value = userId;
                    document.getElementById('status-user-name').textContent = userName;
                    document.getElementById('account-status').value = status;
                });
            });
        });
    </script>
</body>
</html>
