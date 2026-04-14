<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, com.mycompany.caffeinecrazeweb.DBConnection" %>
<%
    // Check if user is admin
    Boolean isAdmin = (Boolean) session.getAttribute("isAdmin");
    if (isAdmin == null || !isAdmin) {
        out.print("Access denied");
        return;
    }
    
    String contextPath = request.getContextPath();
    
    String productIdParam = request.getParameter("product_id");
    if (productIdParam == null || productIdParam.isEmpty()) {
        out.print("Invalid product ID");
        return;
    }
    
    int productId = 0;
    try {
        productId = Integer.parseInt(productIdParam);
    } catch (NumberFormatException e) {
        out.print("Invalid product ID");
        return;
    }
    
    if (productId <= 0) {
        out.print("Invalid product ID");
        return;
    }
    
    String name = null, description = null, category = null, imageUrl = null;
    double price = 0;
    int isAvailable = 0;
    java.sql.Timestamp createdAt = null, updatedAt = null;
    boolean found = false;
    
    Connection conn = null;
    PreparedStatement pstmt = null;
    ResultSet rs = null;
    
    try {
        conn = DBConnection.getConnection();
        pstmt = conn.prepareStatement("SELECT * FROM products WHERE product_id = ?");
        pstmt.setInt(1, productId);
        rs = pstmt.executeQuery();
        
        if (rs.next()) {
            found = true;
            name = rs.getString("name");
            description = rs.getString("description");
            category = rs.getString("category");
            price = rs.getDouble("price");
            isAvailable = rs.getInt("is_available");
            imageUrl = rs.getString("image_url");
            createdAt = rs.getTimestamp("created_at");
            updatedAt = rs.getTimestamp("updated_at");
        }
    } catch (Exception e) {
        out.print("An error occurred while loading product details: " + e.getMessage());
        return;
    } finally {
        if (rs != null) try { rs.close(); } catch (SQLException e) {}
        if (pstmt != null) try { pstmt.close(); } catch (SQLException e) {}
        if (conn != null) try { conn.close(); } catch (SQLException e) {}
    }
    
    if (!found) {
        out.print("Product not found");
        return;
    }
    
    java.text.SimpleDateFormat sdf = new java.text.SimpleDateFormat("MMMM d, yyyy, h:mm a");
%>

<div class="text-center mb-4">
    <% if (imageUrl != null && !imageUrl.isEmpty()) { %>
        <img src="<%= contextPath %>/images/<%= imageUrl %>" alt="<%= name %>" class="img-fluid" style="max-height: 200px;">
    <% } else { %>
        <div class="alert alert-info">No image available</div>
    <% } %>
</div>

<table class="table table-bordered">
    <tr>
        <th>ID</th>
        <td><%= productId %></td>
    </tr>
    <tr>
        <th>Name</th>
        <td><%= name != null ? name : "" %></td>
    </tr>
    <tr>
        <th>Category</th>
        <td><%= category != null ? category : "" %></td>
    </tr>
    <tr>
        <th>Price</th>
        <td>₹<%= String.format("%.2f", price) %></td>
    </tr>
    <tr>
        <th>Description</th>
        <td><%= description != null ? description : "" %></td>
    </tr>
    <tr>
        <th>Status</th>
        <td>
            <% if (isAvailable == 1) { %>
                <span class="badge bg-success">Available</span>
            <% } else { %>
                <span class="badge bg-danger">Not Available</span>
            <% } %>
        </td>
    </tr>
    <tr>
        <th>Created</th>
        <td><%= createdAt != null ? sdf.format(createdAt) : "N/A" %></td>
    </tr>
    <% if (updatedAt != null) { %>
        <tr>
            <th>Last Updated</th>
            <td><%= sdf.format(updatedAt) %></td>
        </tr>
    <% } %>
</table>
