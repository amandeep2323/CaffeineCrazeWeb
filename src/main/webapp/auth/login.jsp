<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ page import="java.sql.*" %>
<%@ page import="org.mindrot.jbcrypt.BCrypt" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%
    String contextPath = request.getContextPath();
    
    // Redirect if already logged in
    if (session.getAttribute("userId") != null) {
        response.sendRedirect(contextPath + "/index.jsp");
        return;
    }
    
    String errorMessage = null;
    String successMessage = null;
    String emailValue = "";
    
    // Handle POST request (login form submission)
    if ("POST".equalsIgnoreCase(request.getMethod())) {
        String email = request.getParameter("email");
        String password = request.getParameter("password");
        emailValue = email != null ? email : "";
        
        if (email == null || email.trim().isEmpty()) {
            errorMessage = "Email is required";
        } else if (password == null || password.isEmpty()) {
            errorMessage = "Password is required";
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
                
                stmt = conn.prepareStatement("SELECT * FROM users WHERE email = ?");
                stmt.setString(1, email.trim());
                rs = stmt.executeQuery();
                
                if (rs.next()) {
                    String storedHash = rs.getString("password_hash");
                    
                    // Verify password using BCrypt
                    if (BCrypt.checkpw(password, storedHash)) {
                        // Login successful - set session attributes
                        session.setAttribute("userId", rs.getInt("user_id"));
                        session.setAttribute("displayName", rs.getString("display_name"));
                        session.setAttribute("email", rs.getString("email"));
                        session.setAttribute("phoneNumber", rs.getString("phone_number"));
                        
                        // Check if admin
                        if (rs.getBoolean("is_admin")) {
                            session.setAttribute("isAdmin", true);
                        }
                        
                        // Update last login
                        PreparedStatement updateStmt = conn.prepareStatement(
                            "UPDATE users SET last_login = CURRENT_TIMESTAMP WHERE user_id = ?"
                        );
                        updateStmt.setInt(1, rs.getInt("user_id"));
                        updateStmt.executeUpdate();
                        updateStmt.close();
                        
                        successMessage = "Login successful! Redirecting...";
                        response.setHeader("Refresh", "1;url=" + contextPath + "/index.jsp");
                    } else {
                        errorMessage = "Invalid email or password";
                    }
                } else {
                    errorMessage = "Invalid email or password";
                }
            } catch (Exception e) {
                e.printStackTrace();
                errorMessage = "Login failed. Please try again.";
            } finally {
                if (rs != null) try { rs.close(); } catch (SQLException e) {}
                if (stmt != null) try { stmt.close(); } catch (SQLException e) {}
                if (conn != null) try { conn.close(); } catch (SQLException e) {}
            }
        }
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Login - Caffeine Craze</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://fonts.googleapis.com/css2?family=Dancing+Script:wght@400..700&family=Edu+AU+VIC+WA+NT+Hand:wght@400..700&display=swap" rel="stylesheet">
    <link href="<%= contextPath %>/css/login.css" rel="stylesheet">
</head>
<body>
    <jsp:include page="../includes/header.jsp" />
    
    <div class="container">
        <h1 class="heading fade-in">Login to Your Account</h1>
        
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
                    <form class="row g-3" method="post" action="<%= contextPath %>/auth/login.jsp">
                        <div class="col-12">
                            <label class="form-label">Email</label>
                            <input type="email" class="form-control" name="email" value="<%= emailValue %>" required>
                        </div>
                        <div class="col-12">
                            <label class="form-label">Password</label>
                            <input type="password" class="form-control" name="password" required>
                        </div>
                        <div class="col-12 mt-4">
                            <button type="submit" class="login-button">Login</button>
                        </div>
                    </form>
                    
                    <div class="register-section mt-4">
                        <p>
                            <a href="#" onclick="alert('Please contact the administrator to reset your password.');">
                                Forgot Password?
                            </a>
                        </p>
                        <p>Don't have an account? <a href="<%= contextPath %>/auth/register.jsp">Register here</a></p>
                    </div>
                </div>
            <% } %>
        </div>
    </div>
    
    <jsp:include page="../includes/footer.jsp" />
</body>
</html>
