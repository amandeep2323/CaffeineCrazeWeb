<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ page import="java.sql.*" %>
<%@ page import="java.util.*" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%
    String contextPath = request.getContextPath();
    
    // Check if user is admin
    Boolean isAdmin = (Boolean) session.getAttribute("isAdmin");
    if (isAdmin == null || !isAdmin) {
        response.sendRedirect(contextPath + "/auth/login.jsp");
        return;
    }
    
    // Statistics
    int totalOrders = 0;
    double totalRevenue = 0;
    int totalUsers = 0;
    int totalProducts = 0;
    
    // Recent orders
    List<Map<String, Object>> recentOrders = new ArrayList<>();
    
    // Popular products
    List<Map<String, Object>> popularProducts = new ArrayList<>();
    
    String error = null;
    
    Connection conn = null;
    Statement stmt = null;
    ResultSet rs = null;
    
    try {
        Class.forName("com.mysql.cj.jdbc.Driver");
        conn = DriverManager.getConnection(
            "jdbc:mysql://localhost:3306/caffeine_craze?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC",
            "root", ""
        );
        
        // Total orders
        stmt = conn.createStatement();
        rs = stmt.executeQuery("SELECT COUNT(*) as total_orders FROM orders");
        if (rs.next()) totalOrders = rs.getInt("total_orders");
        rs.close();
        
        // Total revenue
        rs = stmt.executeQuery("SELECT SUM(total_amount) as total_revenue FROM orders WHERE status != 'cancelled'");
        if (rs.next()) totalRevenue = rs.getDouble("total_revenue");
        rs.close();
        
        // Total users
        rs = stmt.executeQuery("SELECT COUNT(*) as total_users FROM users WHERE account_status = 'active'");
        if (rs.next()) totalUsers = rs.getInt("total_users");
        rs.close();
        
        // Total products
        rs = stmt.executeQuery("SELECT COUNT(*) as total_products FROM products");
        if (rs.next()) totalProducts = rs.getInt("total_products");
        rs.close();
        
        // Recent orders
        rs = stmt.executeQuery(
            "SELECT o.*, u.display_name FROM orders o " +
            "LEFT JOIN users u ON o.user_id = u.user_id " +
            "ORDER BY o.created_at DESC LIMIT 5"
        );
        while (rs.next()) {
            Map<String, Object> order = new HashMap<>();
            order.put("order_id", rs.getInt("order_id"));
            order.put("display_name", rs.getString("display_name"));
            order.put("total_amount", rs.getDouble("total_amount"));
            order.put("status", rs.getString("status"));
            order.put("created_at", rs.getTimestamp("created_at"));
            recentOrders.add(order);
        }
        rs.close();
        
        // Popular products
        rs = stmt.executeQuery(
            "SELECT p.name, p.price, COUNT(oi.item_id) as order_count " +
            "FROM products p " +
            "JOIN order_items oi ON p.product_id = oi.product_id " +
            "GROUP BY p.product_id ORDER BY order_count DESC LIMIT 5"
        );
        while (rs.next()) {
            Map<String, Object> product = new HashMap<>();
            product.put("name", rs.getString("name"));
            product.put("price", rs.getDouble("price"));
            product.put("order_count", rs.getInt("order_count"));
            popularProducts.add(product);
        }
        
    } catch (Exception e) {
        e.printStackTrace();
        error = "An error occurred while loading the dashboard.";
    } finally {
        if (rs != null) try { rs.close(); } catch (SQLException e) {}
        if (stmt != null) try { stmt.close(); } catch (SQLException e) {}
        if (conn != null) try { conn.close(); } catch (SQLException e) {}
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Admin Dashboard - Caffeine Craze</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.1/font/bootstrap-icons.css" rel="stylesheet">
    <link href="<%= contextPath %>/css/admin-style.css" rel="stylesheet">
</head>
<body>
    <jsp:include page="header.jsp" />
    
    <div class="container-fluid">
        <div class="row">
            <jsp:include page="sidebar.jsp" />
            
            <main class="col-md-9 ms-sm-auto col-lg-10 px-md-4 py-4">
                <div class="d-flex justify-content-between flex-wrap flex-md-nowrap align-items-center pt-3 pb-2 mb-3 border-bottom">
                    <h1 class="h2">Dashboard</h1>
                    <div class="btn-toolbar mb-2 mb-md-0">
                        <div class="btn-group me-2">
                            <button type="button" class="btn btn-sm btn-outline-secondary">Export</button>
                        </div>
                    </div>
                </div>
                
                <% if (error != null) { %>
                    <div class="alert alert-danger"><%= error %></div>
                <% } %>
                
                <!-- Stats Cards -->
                <div class="row">
                    <div class="col-md-3 mb-4">
                        <div class="card text-white bg-primary h-100">
                            <div class="card-body">
                                <div class="d-flex justify-content-between align-items-center">
                                    <div>
                                        <h6 class="card-title">Total Orders</h6>
                                        <h2 class="card-text"><%= totalOrders %></h2>
                                    </div>
                                    <i class="bi bi-cart-fill fs-1"></i>
                                </div>
                            </div>
                            <div class="card-footer d-flex align-items-center justify-content-between">
                                <a href="<%= contextPath %>/admin/orders.jsp" class="text-white text-decoration-none">View Details</a>
                                <i class="bi bi-arrow-right text-white"></i>
                            </div>
                        </div>
                    </div>
                    
                    <div class="col-md-3 mb-4">
                        <div class="card text-white bg-success h-100">
                            <div class="card-body">
                                <div class="d-flex justify-content-between align-items-center">
                                    <div>
                                        <h6 class="card-title">Total Revenue</h6>
                                        <h2 class="card-text">₹<%= String.format("%.2f", totalRevenue) %></h2>
                                    </div>
                                    <i class="bi bi-currency-rupee fs-1"></i>
                                </div>
                            </div>
                            <div class="card-footer d-flex align-items-center justify-content-between">
                                <a href="<%= contextPath %>/admin/orders.jsp" class="text-white text-decoration-none">View Details</a>
                                <i class="bi bi-arrow-right text-white"></i>
                            </div>
                        </div>
                    </div>
                    
                    <div class="col-md-3 mb-4">
                        <div class="card text-white bg-info h-100">
                            <div class="card-body">
                                <div class="d-flex justify-content-between align-items-center">
                                    <div>
                                        <h6 class="card-title">Total Users</h6>
                                        <h2 class="card-text"><%= totalUsers %></h2>
                                    </div>
                                    <i class="bi bi-people-fill fs-1"></i>
                                </div>
                            </div>
                            <div class="card-footer d-flex align-items-center justify-content-between">
                                <a href="<%= contextPath %>/admin/users.jsp" class="text-white text-decoration-none">View Details</a>
                                <i class="bi bi-arrow-right text-white"></i>
                            </div>
                        </div>
                    </div>
                    
                    <div class="col-md-3 mb-4">
                        <div class="card text-white bg-warning h-100">
                            <div class="card-body">
                                <div class="d-flex justify-content-between align-items-center">
                                    <div>
                                        <h6 class="card-title">Total Products</h6>
                                        <h2 class="card-text"><%= totalProducts %></h2>
                                    </div>
                                    <i class="bi bi-cup-hot-fill fs-1"></i>
                                </div>
                            </div>
                            <div class="card-footer d-flex align-items-center justify-content-between">
                                <a href="<%= contextPath %>/admin/products.jsp" class="text-white text-decoration-none">View Details</a>
                                <i class="bi bi-arrow-right text-white"></i>
                            </div>
                        </div>
                    </div>
                </div>
                
                <!-- Recent Orders -->
                <div class="row">
                    <div class="col-md-8 mb-4">
                        <div class="card">
                            <div class="card-header">
                                <h5 class="card-title mb-0">Recent Orders</h5>
                            </div>
                            <div class="card-body">
                                <div class="table-responsive">
                                    <table class="table table-striped table-sm">
                                        <thead>
                                            <tr>
                                                <th>Order ID</th>
                                                <th>Customer</th>
                                                <th>Amount</th>
                                                <th>Status</th>
                                                <th>Date</th>
                                            </tr>
                                        </thead>
                                        <tbody>
                                            <% if (recentOrders.isEmpty()) { %>
                                                <tr>
                                                    <td colspan="5" class="text-center">No orders found</td>
                                                </tr>
                                            <% } else { 
                                                for (Map<String, Object> order : recentOrders) {
                                                    String status = (String) order.get("status");
                                                    String badgeColor = "secondary";
                                                    if ("pending".equalsIgnoreCase(status)) badgeColor = "warning";
                                                    else if ("processing".equalsIgnoreCase(status)) badgeColor = "info";
                                                    else if ("delivered".equalsIgnoreCase(status)) badgeColor = "success";
                                                    else if ("cancelled".equalsIgnoreCase(status)) badgeColor = "danger";
                                                    
                                                    java.sql.Timestamp createdAt = (java.sql.Timestamp) order.get("created_at");
                                                    String dateStr = "";
                                                    if (createdAt != null) {
                                                        java.text.SimpleDateFormat sdf = new java.text.SimpleDateFormat("MMM dd, yyyy");
                                                        dateStr = sdf.format(createdAt);
                                                    }
                                            %>
                                                <tr>
                                                    <td>#<%= order.get("order_id") %></td>
                                                    <td><%= order.get("display_name") != null ? order.get("display_name") : "Guest" %></td>
                                                    <td>₹<%= String.format("%.2f", (Double) order.get("total_amount")) %></td>
                                                    <td>
                                                        <span class="badge bg-<%= badgeColor %>">
                                                            <%= status != null ? status.substring(0, 1).toUpperCase() + status.substring(1) : "Unknown" %>
                                                        </span>
                                                    </td>
                                                    <td><%= dateStr %></td>
                                                </tr>
                                            <% } } %>
                                        </tbody>
                                    </table>
                                </div>
                                <div class="text-end mt-3">
                                    <a href="<%= contextPath %>/admin/orders.jsp" class="btn btn-sm btn-primary">View All Orders</a>
                                </div>
                            </div>
                        </div>
                    </div>
                    
                    <!-- Popular Products -->
                    <div class="col-md-4 mb-4">
                        <div class="card">
                            <div class="card-header">
                                <h5 class="card-title mb-0">Popular Products</h5>
                            </div>
                            <div class="card-body">
                                <div class="table-responsive">
                                    <table class="table table-sm">
                                        <thead>
                                            <tr>
                                                <th>Product</th>
                                                <th>Price</th>
                                                <th>Orders</th>
                                            </tr>
                                        </thead>
                                        <tbody>
                                            <% if (popularProducts.isEmpty()) { %>
                                                <tr>
                                                    <td colspan="3" class="text-center">No products found</td>
                                                </tr>
                                            <% } else { 
                                                for (Map<String, Object> product : popularProducts) {
                                            %>
                                                <tr>
                                                    <td><%= product.get("name") %></td>
                                                    <td>₹<%= String.format("%.2f", (Double) product.get("price")) %></td>
                                                    <td><%= product.get("order_count") %></td>
                                                </tr>
                                            <% } } %>
                                        </tbody>
                                    </table>
                                </div>
                                <div class="text-end mt-3">
                                    <a href="<%= contextPath %>/admin/products.jsp" class="btn btn-sm btn-primary">Manage Products</a>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </main>
        </div>
    </div>
    
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
    <script src="<%= contextPath %>/js/admin.js"></script>
</body>
</html>
