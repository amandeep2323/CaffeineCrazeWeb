<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*, com.mycompany.caffeinecrazeweb.DBConnection" %>
<%
    // Check if user is admin
    Boolean isAdmin = (Boolean) session.getAttribute("isAdmin");
    if (isAdmin == null || !isAdmin) {
        out.print("Access denied");
        return;
    }
    
    String userIdParam = request.getParameter("user_id");
    if (userIdParam == null || userIdParam.isEmpty()) {
        out.print("Invalid user ID");
        return;
    }
    
    int userId = 0;
    try {
        userId = Integer.parseInt(userIdParam);
    } catch (NumberFormatException e) {
        out.print("Invalid user ID");
        return;
    }
    
    if (userId <= 0) {
        out.print("Invalid user ID");
        return;
    }
    
    Map<String, Object> user = null;
    List<Map<String, Object>> addresses = new ArrayList<>();
    Map<String, Object> preferences = null;
    List<Map<String, Object>> orders = new ArrayList<>();
    
    Connection conn = null;
    PreparedStatement pstmt = null;
    ResultSet rs = null;
    
    try {
        conn = DBConnection.getConnection();
        
        // Get user details
        pstmt = conn.prepareStatement("SELECT * FROM users WHERE user_id = ?");
        pstmt.setInt(1, userId);
        rs = pstmt.executeQuery();
        
        if (rs.next()) {
            user = new HashMap<>();
            user.put("user_id", rs.getInt("user_id"));
            user.put("first_name", rs.getString("first_name"));
            user.put("last_name", rs.getString("last_name"));
            user.put("display_name", rs.getString("display_name"));
            user.put("email", rs.getString("email"));
            user.put("phone_number", rs.getString("phone_number"));
            user.put("account_status", rs.getString("account_status"));
            user.put("created_at", rs.getTimestamp("created_at"));
            user.put("last_login", rs.getTimestamp("last_login"));
            user.put("last_updated", rs.getTimestamp("last_updated"));
        }
        rs.close();
        pstmt.close();
        
        if (user == null) {
            out.print("User not found");
            return;
        }
        
        // Get user addresses
        pstmt = conn.prepareStatement("SELECT * FROM user_addresses WHERE user_id = ? ORDER BY is_default DESC");
        pstmt.setInt(1, userId);
        rs = pstmt.executeQuery();
        while (rs.next()) {
            Map<String, Object> addr = new HashMap<>();
            addr.put("address_type", rs.getString("address_type"));
            addr.put("is_default", rs.getInt("is_default"));
            addr.put("street", rs.getString("street"));
            addr.put("area", rs.getString("area"));
            addr.put("city", rs.getString("city"));
            addr.put("pin_code", rs.getString("pin_code"));
            addr.put("state", rs.getString("state"));
            addr.put("country", rs.getString("country"));
            addr.put("landmark", rs.getString("landmark"));
            addresses.add(addr);
        }
        rs.close();
        pstmt.close();
        
        // Get user preferences
        pstmt = conn.prepareStatement("SELECT * FROM user_preferences WHERE user_id = ?");
        pstmt.setInt(1, userId);
        rs = pstmt.executeQuery();
        if (rs.next()) {
            preferences = new HashMap<>();
            preferences.put("notifications", rs.getInt("notifications"));
            preferences.put("marketing", rs.getInt("marketing"));
            preferences.put("order_updates", rs.getInt("order_updates"));
        }
        rs.close();
        pstmt.close();
        
        // Get user recent orders
        pstmt = conn.prepareStatement(
            "SELECT o.*, COUNT(oi.item_id) as item_count FROM orders o " +
            "LEFT JOIN order_items oi ON o.order_id = oi.order_id " +
            "WHERE o.user_id = ? GROUP BY o.order_id ORDER BY o.created_at DESC LIMIT 5"
        );
        pstmt.setInt(1, userId);
        rs = pstmt.executeQuery();
        while (rs.next()) {
            Map<String, Object> order = new HashMap<>();
            order.put("order_id", rs.getInt("order_id"));
            order.put("total_amount", rs.getDouble("total_amount"));
            order.put("status", rs.getString("status"));
            order.put("payment_method", rs.getString("payment_method"));
            order.put("created_at", rs.getTimestamp("created_at"));
            order.put("item_count", rs.getInt("item_count"));
            orders.add(order);
        }
        
    } catch (Exception e) {
        out.print("An error occurred while loading user details: " + e.getMessage());
        e.printStackTrace();
        return;
    } finally {
        if (rs != null) try { rs.close(); } catch (SQLException e) {}
        if (pstmt != null) try { pstmt.close(); } catch (SQLException e) {}
        if (conn != null) try { conn.close(); } catch (SQLException e) {}
    }
    
    java.text.SimpleDateFormat sdf = new java.text.SimpleDateFormat("MMMM d, yyyy, h:mm a");
    java.text.SimpleDateFormat sdfShort = new java.text.SimpleDateFormat("MMM dd, yyyy");
    
    String firstName = (String) user.get("first_name");
    String lastName = (String) user.get("last_name");
    String displayName = (String) user.get("display_name");
    String email = (String) user.get("email");
    String phoneNumber = (String) user.get("phone_number");
    String accountStatus = (String) user.get("account_status");
    java.sql.Timestamp createdAt = (java.sql.Timestamp) user.get("created_at");
    java.sql.Timestamp lastLogin = (java.sql.Timestamp) user.get("last_login");
    java.sql.Timestamp lastUpdated = (java.sql.Timestamp) user.get("last_updated");
%>

<div class="row">
    <div class="col-md-6">
        <h5>User Information</h5>
        <table class="table table-bordered">
            <tr>
                <th>User ID</th>
                <td><%= userId %></td>
            </tr>
            <tr>
                <th>Name</th>
                <td><%= (firstName != null ? firstName : "") + " " + (lastName != null ? lastName : "") %></td>
            </tr>
            <tr>
                <th>Display Name</th>
                <td><%= displayName != null ? displayName : "" %></td>
            </tr>
            <tr>
                <th>Email</th>
                <td><%= email != null ? email : "" %></td>
            </tr>
            <tr>
                <th>Phone</th>
                <td><%= phoneNumber != null ? phoneNumber : "Not provided" %></td>
            </tr>
            <tr>
                <th>Status</th>
                <td>
                    <span class="badge bg-<%= getUserStatusBadgeColor(accountStatus) %>">
                        <%= accountStatus != null ? accountStatus.substring(0,1).toUpperCase() + accountStatus.substring(1) : "Unknown" %>
                    </span>
                </td>
            </tr>
            <tr>
                <th>Registered</th>
                <td><%= createdAt != null ? sdf.format(createdAt) : "N/A" %></td>
            </tr>
            <tr>
                <th>Last Login</th>
                <td><%= lastLogin != null ? sdf.format(lastLogin) : "Never" %></td>
            </tr>
            <tr>
                <th>Last Updated</th>
                <td><%= lastUpdated != null ? sdf.format(lastUpdated) : "Never" %></td>
            </tr>
        </table>
    </div>
    
    <div class="col-md-6">
        <h5>User Preferences</h5>
        <% if (preferences != null) { %>
            <table class="table table-bordered">
                <tr>
                    <th>Notifications</th>
                    <td><%= ((Integer)preferences.get("notifications")) == 1 ? "Enabled" : "Disabled" %></td>
                </tr>
                <tr>
                    <th>Marketing Emails</th>
                    <td><%= ((Integer)preferences.get("marketing")) == 1 ? "Enabled" : "Disabled" %></td>
                </tr>
                <tr>
                    <th>Order Updates</th>
                    <td><%= ((Integer)preferences.get("order_updates")) == 1 ? "Enabled" : "Disabled" %></td>
                </tr>
            </table>
        <% } else { %>
            <p>No preferences set.</p>
        <% } %>
        
        <h5 class="mt-4">Addresses</h5>
        <% if (!addresses.isEmpty()) { 
            for (Map<String, Object> addr : addresses) { 
                String addrType = (String) addr.get("address_type");
                int isDefault = addr.get("is_default") != null ? (Integer) addr.get("is_default") : 0;
        %>
            <div class="card mb-3">
                <div class="card-header">
                    <%= addrType != null ? addrType.substring(0,1).toUpperCase() + addrType.substring(1) : "Address" %>
                    <% if (isDefault == 1) { %>
                        <span class="badge bg-primary">Default</span>
                    <% } %>
                </div>
                <div class="card-body">
                    <p class="mb-1"><%= addr.get("street") != null ? addr.get("street") : "" %></p>
                    <p class="mb-1">
                        <%= addr.get("area") != null ? addr.get("area") : "" %>, 
                        <%= addr.get("city") != null ? addr.get("city") : "" %> - 
                        <%= addr.get("pin_code") != null ? addr.get("pin_code") : "" %>
                    </p>
                    <p class="mb-1"><%= addr.get("state") != null ? addr.get("state") : "" %>, <%= addr.get("country") != null ? addr.get("country") : "India" %></p>
                    <% if (addr.get("landmark") != null && !((String)addr.get("landmark")).isEmpty()) { %>
                        <p class="mb-0"><small>Landmark: <%= addr.get("landmark") %></small></p>
                    <% } %>
                </div>
            </div>
        <% } } else { %>
            <p>No addresses found.</p>
        <% } %>
    </div>
</div>

<div class="row mt-4">
    <div class="col-12">
        <h5>Recent Orders</h5>
        <% if (!orders.isEmpty()) { %>
            <div class="table-responsive">
                <table class="table table-striped">
                    <thead>
                        <tr>
                            <th>Order ID</th>
                            <th>Date</th>
                            <th>Amount</th>
                            <th>Status</th>
                            <th>Items</th>
                            <th>Payment Method</th>
                        </tr>
                    </thead>
                    <tbody>
                        <% for (Map<String, Object> order : orders) { 
                            int orderId = (Integer) order.get("order_id");
                            double totalAmount = (Double) order.get("total_amount");
                            String status = (String) order.get("status");
                            String paymentMethod = (String) order.get("payment_method");
                            java.sql.Timestamp orderDate = (java.sql.Timestamp) order.get("created_at");
                            int itemCount = (Integer) order.get("item_count");
                        %>
                            <tr>
                                <td>#<%= orderId %></td>
                                <td><%= orderDate != null ? sdfShort.format(orderDate) : "N/A" %></td>
                                <td>₹<%= String.format("%.2f", totalAmount) %></td>
                                <td>
                                    <span class="badge bg-<%= getOrderStatusBadgeColor(status) %>">
                                        <%= status != null ? status.substring(0,1).toUpperCase() + status.substring(1) : "Unknown" %>
                                    </span>
                                </td>
                                <td><%= itemCount %> items</td>
                                <td><%= paymentMethod != null ? paymentMethod : "" %></td>
                            </tr>
                        <% } %>
                    </tbody>
                </table>
            </div>
        <% } else { %>
            <p>No orders found.</p>
        <% } %>
    </div>
</div>
<%!
    String getUserStatusBadgeColor(String status) {
        if (status == null) return "secondary";
        switch (status.toLowerCase()) {
            case "active": return "success";
            case "inactive": return "warning";
            case "suspended": return "danger";
            default: return "secondary";
        }
    }
    
    String getOrderStatusBadgeColor(String status) {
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
