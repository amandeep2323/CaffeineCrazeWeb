<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ page import="java.sql.*" %>
<%@ page import="java.util.*" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%
    String contextPath = request.getContextPath();
    
    // Check if user is logged in
    Integer userId = (Integer) session.getAttribute("userId");
    if (userId == null) {
        response.sendRedirect(contextPath + "/auth/login.jsp");
        return;
    }
    
    // User data from database
    String displayName = "";
    String email = "";
    String createdAt = "";
    String initials = "";
    
    // Orders list
    List<Map<String, Object>> orders = new ArrayList<>();
    Map<Integer, List<Map<String, Object>>> orderItems = new HashMap<>();
    
    Connection conn = null;
    PreparedStatement stmt = null;
    ResultSet rs = null;
    
    try {
        Class.forName("com.mysql.cj.jdbc.Driver");
        conn = DriverManager.getConnection(
            "jdbc:mysql://localhost:3306/caffeine_craze?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC",
            "root", ""
        );
        
        // Get user data
        stmt = conn.prepareStatement("SELECT * FROM users WHERE user_id = ?");
        stmt.setInt(1, userId);
        rs = stmt.executeQuery();
        
        if (rs.next()) {
            displayName = rs.getString("display_name");
            email = rs.getString("email");
            createdAt = rs.getString("created_at");
            
            // Calculate initials
            String[] nameParts = displayName.split(" ");
            StringBuilder sb = new StringBuilder();
            for (String part : nameParts) {
                if (!part.isEmpty()) {
                    sb.append(Character.toUpperCase(part.charAt(0)));
                }
            }
            initials = sb.toString();
        } else {
            session.invalidate();
            response.sendRedirect(contextPath + "/auth/login.jsp");
            return;
        }
        
        rs.close();
        stmt.close();
        
        // Get user orders with delivery info (LEFT JOIN to include orders without delivery info)
        stmt = conn.prepareStatement(
            "SELECT o.*, od.full_name, od.phone_number, od.street_address, od.city, od.area, od.pin_code " +
            "FROM orders o " +
            "LEFT JOIN order_delivery od ON o.order_id = od.order_id " +
            "WHERE o.user_id = ? " +
            "ORDER BY o.created_at DESC"
        );
        stmt.setInt(1, userId);
        rs = stmt.executeQuery();
        
        List<Integer> orderIds = new ArrayList<>();
        while (rs.next()) {
            Map<String, Object> order = new HashMap<>();
            int orderId = rs.getInt("order_id");
            order.put("order_id", orderId);
            order.put("status", rs.getString("status"));
            order.put("total_amount", rs.getDouble("total_amount"));
            order.put("created_at", rs.getTimestamp("created_at"));
            order.put("full_name", rs.getString("full_name"));
            order.put("street_address", rs.getString("street_address"));
            order.put("area", rs.getString("area"));
            order.put("city", rs.getString("city"));
            order.put("pin_code", rs.getString("pin_code"));
            orders.add(order);
            orderIds.add(orderId);
        }
        
        rs.close();
        stmt.close();
        
        // Get order items for all orders
        if (!orderIds.isEmpty()) {
            StringBuilder placeholders = new StringBuilder();
            for (int i = 0; i < orderIds.size(); i++) {
                placeholders.append(i == 0 ? "?" : ",?");
            }
            
            stmt = conn.prepareStatement(
                "SELECT oi.*, p.name FROM order_items oi " +
                "JOIN products p ON oi.product_id = p.product_id " +
                "WHERE oi.order_id IN (" + placeholders.toString() + ")"
            );
            
            for (int i = 0; i < orderIds.size(); i++) {
                stmt.setInt(i + 1, orderIds.get(i));
            }
            
            rs = stmt.executeQuery();
            
            while (rs.next()) {
                int orderId = rs.getInt("order_id");
                Map<String, Object> item = new HashMap<>();
                item.put("name", rs.getString("name"));
                item.put("quantity", rs.getInt("quantity"));
                item.put("price", rs.getDouble("price"));
                
                if (!orderItems.containsKey(orderId)) {
                    orderItems.put(orderId, new ArrayList<>());
                }
                orderItems.get(orderId).add(item);
            }
        }
        
    } catch (Exception e) {
        e.printStackTrace();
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
    <title>My Profile - Caffeine Craze</title>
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
        }
        
        .order-history-item {
            background-color: white;
            border-radius: 8px;
            padding: 15px;
            margin-bottom: 10px;
            box-shadow: 0 2px 5px rgba(0, 0, 0, 0.05);
        }
        
        .logout-button {
            background-color: #dc3545;
        }
        
        .logout-button:hover {
            background-color: #bd2130;
        }
    </style>
</head>
<body>
    <jsp:include page="includes/header.jsp" />

    <div class="container">
        <h1 class="heading fade-in">My Profile</h1>
        
        <div class="form-container fade-in">
            <div class="profile-section">
                <div class="profile-header">
                    <div class="profile-avatar" id="profile-avatar">
                        <%= initials %>
                    </div>
                    <div>
                        <div class="profile-name"><%= displayName %></div>
                        <div class="profile-email"><%= email %></div>
                    </div>
                </div>
                
                <h3>Account Information</h3>
                <%
                    String memberSince = "";
                    try {
                        java.text.SimpleDateFormat inputFormat = new java.text.SimpleDateFormat("yyyy-MM-dd HH:mm:ss");
                        java.text.SimpleDateFormat outputFormat = new java.text.SimpleDateFormat("MMMM d, yyyy");
                        java.util.Date date = inputFormat.parse(createdAt);
                        memberSince = outputFormat.format(date);
                    } catch (Exception e) {
                        memberSince = createdAt;
                    }
                %>
                <p>Member since: <%= memberSince %></p>
                
                <h3>Order History</h3>
                <div id="order-history">
                    <% if (orders.isEmpty()) { %>
                        <div id="no-orders">
                            <p>No previous orders found.</p>
                            <a href="<%= contextPath %>/menu.jsp" class="btn btn-primary mt-2">Browse Menu</a>
                        </div>
                    <% } else { %>
                        <div id="orders-list">
                            <% for (Map<String, Object> order : orders) {
                                int orderId = (Integer) order.get("order_id");
                                String status = (String) order.get("status");
                                double totalAmount = (Double) order.get("total_amount");
                                java.sql.Timestamp orderDate = (java.sql.Timestamp) order.get("created_at");
                                
                                java.text.SimpleDateFormat dateFormat = new java.text.SimpleDateFormat("MMMM d, yyyy");
                                java.text.SimpleDateFormat timeFormat = new java.text.SimpleDateFormat("h:mm a");
                                String formattedDate = dateFormat.format(orderDate);
                                String formattedTime = timeFormat.format(orderDate);
                                
                                String badgeColor = getStatusBadgeColor(status);
                            %>
                                <div class="order-history-item mb-3">
                                    <div class="d-flex justify-content-between align-items-center mb-2">
                                        <h5 class="mb-0">Order #<%= orderId %></h5>
                                        <span class="badge bg-<%= badgeColor %>"><%= status != null ? status.substring(0, 1).toUpperCase() + status.substring(1) : "Unknown" %></span>
                                    </div>
                                    <p class="text-muted">Placed on <%= formattedDate %> at <%= formattedTime %></p>
                                    <hr>
                                    <div class="order-items mb-3">
                                        <% 
                                        List<Map<String, Object>> items = orderItems.get(orderId);
                                        if (items != null) {
                                            for (Map<String, Object> item : items) {
                                                String itemName = (String) item.get("name");
                                                int quantity = (Integer) item.get("quantity");
                                                double price = (Double) item.get("price");
                                        %>
                                            <div class="d-flex justify-content-between">
                                                <span><%= itemName %> x <%= quantity %></span>
                                                <span>₹<%= String.format("%.2f", price * quantity) %></span>
                                            </div>
                                        <% 
                                            }
                                        } 
                                        %>
                                    </div>
                                    <div class="d-flex justify-content-between fw-bold">
                                        <span>Total:</span>
                                        <span>₹<%= String.format("%.2f", totalAmount) %></span>
                                    </div>
                                    <div class="mt-3">
                                        <p class="mb-1"><strong>Delivery Address:</strong></p>
                                        <p class="mb-0"><%= order.get("full_name") %></p>
                                        <p class="mb-0"><%= order.get("street_address") %></p>
                                        <p class="mb-0"><%= order.get("area") %>, <%= order.get("city") %> - <%= order.get("pin_code") %></p>
                                    </div>
                                </div>
                            <% } %>
                        </div>
                    <% } %>
                </div>
                
                <div class="mt-4">
                    <a href="<%= contextPath %>/profile_edit.jsp" class="login-button" style="display: inline-block; text-decoration: none; text-align: center; margin-bottom: 15px; background-color: #9c5a5a;">Manage Profile</a>
                    <a href="<%= contextPath %>/logout.jsp" class="login-button logout-button" style="display: inline-block; text-decoration: none; text-align: center;">Logout</a>
                </div>
            </div>
        </div>
    </div>

    <jsp:include page="includes/footer.jsp" />
</body>
</html>
<%!
    // Helper method for badge color
    String getStatusBadgeColor(String status) {
        if (status == null) return "secondary";
        switch (status.toLowerCase()) {
            case "pending": return "warning";
            case "processing": return "info";
            case "delivered": return "success";
            case "cancelled": return "danger";
            default: return "secondary";
        }
    }
%>
