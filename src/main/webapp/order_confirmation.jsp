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
    
    // Check if order was successful
    Boolean orderSuccess = (Boolean) session.getAttribute("orderSuccess");
    Integer orderId = (Integer) session.getAttribute("orderId");
    
    if (orderSuccess == null || orderId == null) {
        response.sendRedirect(contextPath + "/cart.jsp");
        return;
    }
    
    // Order data
    double totalAmount = 0;
    String orderCreatedAt = "";
    String fullName = "";
    String streetAddress = "";
    String area = "";
    String city = "";
    String pinCode = "";
    String phoneNumber = "";
    
    // Order items
    List<Map<String, Object>> orderItems = new ArrayList<>();
    
    Connection conn = null;
    PreparedStatement stmt = null;
    ResultSet rs = null;
    
    try {
        Class.forName("com.mysql.cj.jdbc.Driver");
        conn = DriverManager.getConnection(
            "jdbc:mysql://localhost:3306/caffeine_craze?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC",
            "root", ""
        );
        
        // Get order details
        stmt = conn.prepareStatement(
            "SELECT o.*, od.full_name, od.phone_number, od.street_address, od.city, od.area, od.pin_code " +
            "FROM orders o " +
            "JOIN order_delivery od ON o.order_id = od.order_id " +
            "WHERE o.order_id = ? AND o.user_id = ?"
        );
        stmt.setInt(1, orderId);
        stmt.setInt(2, userId);
        rs = stmt.executeQuery();
        
        if (!rs.next()) {
            response.sendRedirect(contextPath + "/cart.jsp");
            return;
        }
        
        totalAmount = rs.getDouble("total_amount");
        orderCreatedAt = rs.getString("created_at");
        fullName = rs.getString("full_name");
        streetAddress = rs.getString("street_address");
        area = rs.getString("area");
        city = rs.getString("city");
        pinCode = rs.getString("pin_code");
        phoneNumber = rs.getString("phone_number");
        
        rs.close();
        stmt.close();
        
        // Get order items
        stmt = conn.prepareStatement(
            "SELECT oi.*, p.name, p.image_url " +
            "FROM order_items oi " +
            "JOIN products p ON oi.product_id = p.product_id " +
            "WHERE oi.order_id = ?"
        );
        stmt.setInt(1, orderId);
        rs = stmt.executeQuery();
        
        while (rs.next()) {
            Map<String, Object> item = new HashMap<>();
            item.put("name", rs.getString("name"));
            item.put("quantity", rs.getInt("quantity"));
            item.put("price", rs.getDouble("price"));
            item.put("image_url", rs.getString("image_url"));
            orderItems.add(item);
        }
        
    } catch (Exception e) {
        e.printStackTrace();
        response.sendRedirect(contextPath + "/cart.jsp");
        return;
    } finally {
        if (rs != null) try { rs.close(); } catch (SQLException e) {}
        if (stmt != null) try { stmt.close(); } catch (SQLException e) {}
        if (conn != null) try { conn.close(); } catch (SQLException e) {}
    }
    
    // Clear session variables
    session.removeAttribute("orderSuccess");
    session.removeAttribute("orderId");
    
    // Format date
    String formattedDate = "";
    try {
        java.text.SimpleDateFormat inputFormat = new java.text.SimpleDateFormat("yyyy-MM-dd HH:mm:ss");
        java.text.SimpleDateFormat outputFormat = new java.text.SimpleDateFormat("MMMM d, yyyy, h:mm a");
        java.util.Date date = inputFormat.parse(orderCreatedAt);
        formattedDate = outputFormat.format(date);
    } catch (Exception e) {
        formattedDate = orderCreatedAt;
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Order Confirmation - Caffeine Craze</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://fonts.googleapis.com/css2?family=Dancing+Script:wght@400..700&family=Edu+AU+VIC+WA+NT+Hand:wght@400..700&display=swap" rel="stylesheet">
    <link href="<%= contextPath %>/css/style.css" rel="stylesheet">
    <link href="<%= contextPath %>/css/order-styles.css" rel="stylesheet">
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    
    <div class="container mt-5">
        <div class="row justify-content-center">
            <div class="col-md-8">
                <div class="form-container fade-in">
                    <div class="order-confirmation">
                        <div class="alert alert-success">
                            <h4>Thank You for Your Order!</h4>
                            <p>Your order has been placed successfully.</p>
                        </div>
                        
                        <div class="card mb-4">
                            <div class="card-header bg-primary text-white">
                                <h5 class="mb-0">Order #<%= orderId %></h5>
                            </div>
                            <div class="card-body">
                                <p><strong>Date:</strong> <%= formattedDate %></p>
                                <p><strong>Status:</strong> <span class="badge bg-warning">Pending</span></p>
                                <p><strong>Payment Method:</strong> Cash on Delivery</p>
                                <p><strong>Total Amount:</strong> ₹<%= String.format("%.2f", totalAmount) %></p>
                            </div>
                        </div>
                        
                        <div class="card mb-4">
                            <div class="card-header bg-primary text-white">
                                <h5 class="mb-0">Delivery Address</h5>
                            </div>
                            <div class="card-body">
                                <p><strong><%= fullName %></strong></p>
                                <p><%= streetAddress %></p>
                                <p><%= area %>, <%= city %> - <%= pinCode %></p>
                                <p><strong>Phone:</strong> <%= phoneNumber %></p>
                            </div>
                        </div>
                        
                        <div class="card mb-4">
                            <div class="card-header bg-primary text-white">
                                <h5 class="mb-0">Order Items</h5>
                            </div>
                            <div class="card-body">
                                <div class="table-responsive">
                                    <table class="table">
                                        <thead>
                                            <tr>
                                                <th>Item</th>
                                                <th>Quantity</th>
                                                <th>Price</th>
                                                <th>Total</th>
                                            </tr>
                                        </thead>
                                        <tbody>
                                            <% for (Map<String, Object> item : orderItems) { 
                                                String itemName = (String) item.get("name");
                                                int quantity = (Integer) item.get("quantity");
                                                double price = (Double) item.get("price");
                                            %>
                                                <tr>
                                                    <td><%= itemName %></td>
                                                    <td><%= quantity %></td>
                                                    <td>₹<%= String.format("%.2f", price) %></td>
                                                    <td>₹<%= String.format("%.2f", price * quantity) %></td>
                                                </tr>
                                            <% } %>
                                        </tbody>
                                        <tfoot>
                                            <tr>
                                                <th colspan="3" class="text-end">Total:</th>
                                                <th>₹<%= String.format("%.2f", totalAmount) %></th>
                                            </tr>
                                        </tfoot>
                                    </table>
                                </div>
                            </div>
                        </div>
                        
                        <div class="text-center mt-4">
                            <a href="<%= contextPath %>/index.jsp" class="btn btn-primary">Return to Home</a>
                            <a href="<%= contextPath %>/profile.jsp" class="btn btn-secondary">View Your Orders</a>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>
    
    <jsp:include page="includes/footer.jsp" />
    
    <script>
        // Clear cart on successful order
        document.addEventListener('DOMContentLoaded', function() {
            if (typeof CartManager !== 'undefined') {
                CartManager.clearCart();
            }
        });
    </script>
</body>
</html>
