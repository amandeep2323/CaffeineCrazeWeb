<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*, com.mycompany.caffeinecrazeweb.DBConnection" %>
<%
    // Check if user is admin
    Boolean isAdmin = (Boolean) session.getAttribute("isAdmin");
    if (isAdmin == null || !isAdmin) {
        out.print("Access denied");
        return;
    }
    
    String orderIdParam = request.getParameter("order_id");
    if (orderIdParam == null || orderIdParam.isEmpty()) {
        out.print("Invalid order ID");
        return;
    }
    
    int orderId = 0;
    try {
        orderId = Integer.parseInt(orderIdParam);
    } catch (NumberFormatException e) {
        out.print("Invalid order ID");
        return;
    }
    
    if (orderId <= 0) {
        out.print("Invalid order ID");
        return;
    }
    
    Map<String, Object> order = null;
    Map<String, Object> delivery = null;
    List<Map<String, Object>> orderItems = new ArrayList<>();
    
    Connection conn = null;
    PreparedStatement pstmt = null;
    ResultSet rs = null;
    
    try {
        conn = DBConnection.getConnection();
        
        // Get order details
        pstmt = conn.prepareStatement(
            "SELECT o.*, u.display_name, u.email, u.phone_number " +
            "FROM orders o LEFT JOIN users u ON o.user_id = u.user_id " +
            "WHERE o.order_id = ?"
        );
        pstmt.setInt(1, orderId);
        rs = pstmt.executeQuery();
        
        if (rs.next()) {
            order = new HashMap<>();
            order.put("order_id", rs.getInt("order_id"));
            order.put("display_name", rs.getString("display_name"));
            order.put("email", rs.getString("email"));
            order.put("phone_number", rs.getString("phone_number"));
            order.put("status", rs.getString("status"));
            order.put("payment_method", rs.getString("payment_method"));
            order.put("total_amount", rs.getDouble("total_amount"));
            order.put("created_at", rs.getTimestamp("created_at"));
        }
        rs.close();
        pstmt.close();
        
        if (order == null) {
            out.print("Order not found");
            return;
        }
        
        // Get order items
        pstmt = conn.prepareStatement(
            "SELECT oi.*, p.name, p.image_url FROM order_items oi " +
            "LEFT JOIN products p ON oi.product_id = p.product_id WHERE oi.order_id = ?"
        );
        pstmt.setInt(1, orderId);
        rs = pstmt.executeQuery();
        
        while (rs.next()) {
            Map<String, Object> item = new HashMap<>();
            item.put("name", rs.getString("name"));
            item.put("quantity", rs.getInt("quantity"));
            item.put("price", rs.getDouble("price"));
            item.put("image_url", rs.getString("image_url"));
            orderItems.add(item);
        }
        rs.close();
        pstmt.close();
        
        // Get delivery details
        pstmt = conn.prepareStatement("SELECT * FROM order_delivery WHERE order_id = ?");
        pstmt.setInt(1, orderId);
        rs = pstmt.executeQuery();
        
        if (rs.next()) {
            delivery = new HashMap<>();
            delivery.put("full_name", rs.getString("full_name"));
            delivery.put("phone_number", rs.getString("phone_number"));
            delivery.put("street_address", rs.getString("street_address"));
            delivery.put("area", rs.getString("area"));
            delivery.put("city", rs.getString("city"));
            delivery.put("pin_code", rs.getString("pin_code"));
            delivery.put("landmark", rs.getString("landmark"));
            delivery.put("instructions", rs.getString("instructions"));
            delivery.put("address_type", rs.getString("address_type"));
        }
        
    } catch (Exception e) {
        out.print("An error occurred while loading order details: " + e.getMessage());
        e.printStackTrace();
        return;
    } finally {
        if (rs != null) try { rs.close(); } catch (SQLException e) {}
        if (pstmt != null) try { pstmt.close(); } catch (SQLException e) {}
        if (conn != null) try { conn.close(); } catch (SQLException e) {}
    }
    
    // Format date
    java.text.SimpleDateFormat sdf = new java.text.SimpleDateFormat("MMMM d, yyyy, h:mm a");
    String formattedDate = sdf.format((Timestamp) order.get("created_at"));
    String status = (String) order.get("status");
    String badgeColor = getStatusBadgeColor(status);
%>

<div class="row">
    <div class="col-md-6">
        <h5>Order Information</h5>
        <table class="table table-bordered">
            <tr>
                <th>Order ID</th>
                <td>#<%= order.get("order_id") %></td>
            </tr>
            <tr>
                <th>Date</th>
                <td><%= formattedDate %></td>
            </tr>
            <tr>
                <th>Status</th>
                <td>
                    <span class="badge bg-<%= badgeColor %>">
                        <%= status != null ? status.substring(0, 1).toUpperCase() + status.substring(1) : "Unknown" %>
                    </span>
                </td>
            </tr>
            <tr>
                <th>Payment Method</th>
                <td><%= order.get("payment_method") != null ? order.get("payment_method") : "N/A" %></td>
            </tr>
            <tr>
                <th>Total Amount</th>
                <td>₹<%= String.format("%.2f", (Double) order.get("total_amount")) %></td>
            </tr>
        </table>
    </div>
    
    <div class="col-md-6">
        <h5>Customer Information</h5>
        <table class="table table-bordered">
            <tr>
                <th>Name</th>
                <td><%= order.get("display_name") != null ? order.get("display_name") : "Guest" %></td>
            </tr>
            <tr>
                <th>Email</th>
                <td><%= order.get("email") != null ? order.get("email") : "N/A" %></td>
            </tr>
            <tr>
                <th>Phone</th>
                <td><%= order.get("phone_number") != null ? order.get("phone_number") : "N/A" %></td>
            </tr>
        </table>
    </div>
</div>

<div class="row mt-4">
    <div class="col-md-6">
        <h5>Delivery Address</h5>
        <% if (delivery != null) { %>
            <table class="table table-bordered">
                <tr>
                    <th>Name</th>
                    <td><%= delivery.get("full_name") %></td>
                </tr>
                <tr>
                    <th>Phone</th>
                    <td><%= delivery.get("phone_number") %></td>
                </tr>
                <tr>
                    <th>Address</th>
                    <td>
                        <%= delivery.get("street_address") %><br>
                        <%= delivery.get("area") %>, <%= delivery.get("city") %> - <%= delivery.get("pin_code") %>
                    </td>
                </tr>
                <% if (delivery.get("landmark") != null && !((String)delivery.get("landmark")).isEmpty()) { %>
                    <tr>
                        <th>Landmark</th>
                        <td><%= delivery.get("landmark") %></td>
                    </tr>
                <% } %>
                <% if (delivery.get("instructions") != null && !((String)delivery.get("instructions")).isEmpty()) { %>
                    <tr>
                        <th>Instructions</th>
                        <td><%= delivery.get("instructions") %></td>
                    </tr>
                <% } %>
                <% if (delivery.get("address_type") != null) { 
                    String addrType = (String) delivery.get("address_type");
                %>
                    <tr>
                        <th>Address Type</th>
                        <td><%= addrType.substring(0, 1).toUpperCase() + addrType.substring(1) %></td>
                    </tr>
                <% } %>
            </table>
        <% } else { %>
            <p>No delivery information available.</p>
        <% } %>
    </div>
    
    <div class="col-md-6">
        <h5>Order Items</h5>
        <% if (!orderItems.isEmpty()) { %>
            <table class="table table-bordered">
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
                            <td><%= itemName != null ? itemName : "Unknown" %></td>
                            <td><%= quantity %></td>
                            <td>₹<%= String.format("%.2f", price) %></td>
                            <td>₹<%= String.format("%.2f", price * quantity) %></td>
                        </tr>
                    <% } %>
                </tbody>
                <tfoot>
                    <tr>
                        <th colspan="3" class="text-end">Total:</th>
                        <th>₹<%= String.format("%.2f", (Double) order.get("total_amount")) %></th>
                    </tr>
                </tfoot>
            </table>
        <% } else { %>
            <p>No items found for this order.</p>
        <% } %>
    </div>
</div>
<%!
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
