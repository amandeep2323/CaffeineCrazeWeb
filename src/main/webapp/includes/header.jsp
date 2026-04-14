<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%
    // Get context path for URL building
    String contextPath = request.getContextPath();
    
    // Check if user is logged in
    Boolean isLoggedIn = session.getAttribute("userId") != null;
    String displayName = (String) session.getAttribute("displayName");
    Boolean isAdmin = session.getAttribute("isAdmin") != null && (Boolean) session.getAttribute("isAdmin");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <!-- Bootstrap CSS -->
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <!-- Bootstrap Icons -->
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.1/font/bootstrap-icons.css" rel="stylesheet">
    <!-- Google Fonts -->
    <link href="https://fonts.googleapis.com/css2?family=Dancing+Script:wght@400..700&family=Edu+AU+VIC+WA+NT+Hand:wght@400..700&display=swap" rel="stylesheet">
    <!-- Custom CSS -->
    <link href="<%= contextPath %>/css/style.css" rel="stylesheet">
    <link href="<%= contextPath %>/css/order-styles.css" rel="stylesheet">
    <link href="<%= contextPath %>/css/cart.css" rel="stylesheet">
</head>
<body>
    <!-- Navbar -->
    <nav class="navbar navbar-expand-lg navbar-custom">
        <div class="container-fluid">
            <a class="navbar-brand" href="<%= contextPath %>/index.jsp">
                <img src="<%= contextPath %>/images/Cafe-logo.png" alt="Cafe Logo" style="border-style: groove; border-color: black; height:80px;width:80px">
                Caffeine Craze
            </a>
            <button class="navbar-toggler" type="button" data-bs-toggle="collapse" data-bs-target="#navbarNav" aria-controls="navbarNav" aria-expanded="false" aria-label="Toggle navigation">
                <span class="navbar-toggler-icon"></span>
            </button>
            <div class="collapse navbar-collapse" id="navbarNav">
                <ul class="navbar-nav ms-auto">
                    <li class="nav-item">
                        <a class="nav-link" href="<%= contextPath %>/index.jsp">
                            <img src="<%= contextPath %>/images/homeicon.png" alt="Home Icon" class="navbar-icon"> Home
                        </a>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link" href="<%= contextPath %>/menu.jsp">
                            <img src="<%= contextPath %>/images/menuicon.png" alt="Menu Icon" class="navbar-icon"> Menu
                        </a>
                    </li>
                    <li class="nav-item">
                        <a class="nav-link" href="<%= contextPath %>/cart.jsp">
                            <div class="cart-count-badge">
                                <img src="<%= contextPath %>/images/carticon.png" alt="Cart Icon" class="navbar-icon"> 
                                Order Now
                                <span id="cart-count">0</span>
                            </div>
                        </a>
                    </li>
                    <li class="nav-item">
                        <% if (isLoggedIn) { %>
                            <a class="nav-link" href="<%= contextPath %>/profile.jsp">
                                <img src="<%= contextPath %>/images/usericon.png" alt="User Icon" class="navbar-icon"> My Profile
                            </a>
                        <% } else { %>
                            <a class="nav-link" href="<%= contextPath %>/auth/login.jsp">
                                <img src="<%= contextPath %>/images/usericon.png" alt="User Icon" class="navbar-icon"> Login
                            </a>
                        <% } %>
                    </li>
                    <% if (isAdmin) { %>
                    <li class="nav-item">
                        <a class="nav-link" href="<%= contextPath %>/admin/index.jsp">
                            <i class="bi bi-gear-fill me-1"></i> Admin Panel
                        </a>
                    </li>
                    <% } %>
                </ul>
            </div>
        </div>
    </nav>

