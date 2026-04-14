<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*, com.mycompany.caffeinecrazeweb.DBConnection" %>
<%
    // Check if user is admin
    Boolean isAdmin = (Boolean) session.getAttribute("isAdmin");
    if (isAdmin == null || !isAdmin) {
        response.sendRedirect(request.getContextPath() + "/auth/login.jsp");
        return;
    }
    
    String contextPath = request.getContextPath();
    
    // Get filter parameters
    String statusFilter = request.getParameter("status");
    if (statusFilter == null) statusFilter = "";
    String dateFrom = request.getParameter("date_from");
    if (dateFrom == null) dateFrom = "";
    String dateTo = request.getParameter("date_to");
    if (dateTo == null) dateTo = "";
    String search = request.getParameter("search");
    if (search == null) search = "";
    
    // Pagination
    int currentPage = 1;
    try {
        String pageParam = request.getParameter("page");
        if (pageParam != null) currentPage = Integer.parseInt(pageParam);
    } catch (NumberFormatException e) { currentPage = 1; }
    int perPage = 10;
    int offset = (currentPage - 1) * perPage;
    
    String error = null;
    String success = null;
    int totalOrders = 0;
    int totalPages = 0;
    List<Map<String, Object>> orders = new ArrayList<>();
    
    Connection conn = null;
    PreparedStatement pstmt = null;
    ResultSet rs = null;
    
    try {
        conn = DBConnection.getConnection();
        
        // Handle order status update (POST)
        if ("POST".equalsIgnoreCase(request.getMethod()) && request.getParameter("update_order") != null) {
            int orderId = Integer.parseInt(request.getParameter("order_id"));
            String newStatus = request.getParameter("status");
            String paymentMethod = request.getParameter("payment_method");
            
            pstmt = conn.prepareStatement(
                "UPDATE orders SET status = ?, payment_method = ?, updated_at = CURRENT_TIMESTAMP WHERE order_id = ?"
            );
            pstmt.setString(1, newStatus);
            pstmt.setString(2, paymentMethod);
            pstmt.setInt(3, orderId);
            pstmt.executeUpdate();
            pstmt.close();
            
            response.sendRedirect("orders.jsp?status=" + statusFilter + "&date_from=" + dateFrom + "&date_to=" + dateTo + "&search=" + search + "&page=" + currentPage + "&success=1");
            return;
        }
        
        // Success message from redirect
        if (request.getParameter("success") != null) {
            success = "Order has been updated successfully.";
        }
        
        // Build count query
        StringBuilder countQuery = new StringBuilder("SELECT COUNT(*) as total FROM orders o WHERE 1=1");
        List<Object> params = new ArrayList<>();
        
        if (!statusFilter.isEmpty()) {
            countQuery.append(" AND o.status = ?");
            params.add(statusFilter);
        }
        if (!dateFrom.isEmpty()) {
            countQuery.append(" AND DATE(o.created_at) >= ?");
            params.add(dateFrom);
        }
        if (!dateTo.isEmpty()) {
            countQuery.append(" AND DATE(o.created_at) <= ?");
            params.add(dateTo);
        }
        if (!search.isEmpty()) {
            countQuery.append(" AND (o.order_id LIKE ? OR EXISTS (SELECT 1 FROM users u WHERE u.user_id = o.user_id AND u.display_name LIKE ?))");
            params.add("%" + search + "%");
            params.add("%" + search + "%");
        }
        
        // Get total count
        pstmt = conn.prepareStatement(countQuery.toString());
        for (int i = 0; i < params.size(); i++) {
            pstmt.setObject(i + 1, params.get(i));
        }
        rs = pstmt.executeQuery();
        if (rs.next()) {
            totalOrders = rs.getInt("total");
        }
        rs.close();
        pstmt.close();
        
        totalPages = (int) Math.ceil((double) totalOrders / perPage);
        
        // Build main query
        StringBuilder query = new StringBuilder(
            "SELECT o.*, u.display_name FROM orders o LEFT JOIN users u ON o.user_id = u.user_id WHERE 1=1"
        );
        params.clear();
        
        if (!statusFilter.isEmpty()) {
            query.append(" AND o.status = ?");
            params.add(statusFilter);
        }
        if (!dateFrom.isEmpty()) {
            query.append(" AND DATE(o.created_at) >= ?");
            params.add(dateFrom);
        }
        if (!dateTo.isEmpty()) {
            query.append(" AND DATE(o.created_at) <= ?");
            params.add(dateTo);
        }
        if (!search.isEmpty()) {
            query.append(" AND (o.order_id LIKE ? OR u.display_name LIKE ?)");
            params.add("%" + search + "%");
            params.add("%" + search + "%");
        }
        
        query.append(" ORDER BY o.created_at DESC LIMIT ?, ?");
        params.add(offset);
        params.add(perPage);
        
        pstmt = conn.prepareStatement(query.toString());
        for (int i = 0; i < params.size(); i++) {
            pstmt.setObject(i + 1, params.get(i));
        }
        rs = pstmt.executeQuery();
        
        while (rs.next()) {
            Map<String, Object> order = new HashMap<>();
            order.put("order_id", rs.getInt("order_id"));
            order.put("user_id", rs.getInt("user_id"));
            order.put("display_name", rs.getString("display_name"));
            order.put("total_amount", rs.getDouble("total_amount"));
            order.put("status", rs.getString("status"));
            order.put("payment_method", rs.getString("payment_method"));
            order.put("created_at", rs.getTimestamp("created_at"));
            orders.add(order);
        }
        rs.close();
        pstmt.close();
        
    } catch (Exception e) {
        error = "An error occurred while loading orders: " + e.getMessage();
        e.printStackTrace();
    } finally {
        if (rs != null) try { rs.close(); } catch (SQLException e) {}
        if (pstmt != null) try { pstmt.close(); } catch (SQLException e) {}
        if (conn != null) try { conn.close(); } catch (SQLException e) {}
    }
%>

<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Manage Orders - Caffeine Craze Admin</title>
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
                    <h1 class="h2">Manage Orders</h1>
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
                        <h5 class="card-title mb-0">Filter Orders</h5>
                    </div>
                    <div class="card-body">
                        <form action="orders.jsp" method="get" class="row g-3">
                            <div class="col-md-3">
                                <label class="form-label">Order Status</label>
                                <select name="status" class="form-select">
                                    <option value="">All Statuses</option>
                                    <option value="pending" <%= "pending".equals(statusFilter) ? "selected" : "" %>>Pending</option>
                                    <option value="processing" <%= "processing".equals(statusFilter) ? "selected" : "" %>>Processing</option>
                                    <option value="delivered" <%= "delivered".equals(statusFilter) ? "selected" : "" %>>Delivered</option>
                                    <option value="cancelled" <%= "cancelled".equals(statusFilter) ? "selected" : "" %>>Cancelled</option>
                                </select>
                            </div>
                            <div class="col-md-3">
                                <label class="form-label">Date From</label>
                                <input type="date" name="date_from" class="form-control" value="<%= dateFrom %>">
                            </div>
                            <div class="col-md-3">
                                <label class="form-label">Date To</label>
                                <input type="date" name="date_to" class="form-control" value="<%= dateTo %>">
                            </div>
                            <div class="col-md-3">
                                <label class="form-label">Search</label>
                                <div class="input-group">
                                    <input type="text" name="search" class="form-control" placeholder="Order ID or Customer" value="<%= search %>">
                                    <button class="btn btn-primary" type="submit">
                                        <i class="bi bi-search"></i>
                                    </button>
                                </div>
                            </div>
                        </form>
                    </div>
                </div>
                
                <!-- Orders Table -->
                <div class="card">
                    <div class="card-header">
                        <div class="d-flex justify-content-between align-items-center">
                            <h5 class="card-title mb-0">Orders List</h5>
                            <span>Total: <%= totalOrders %> orders</span>
                        </div>
                    </div>
                    <div class="card-body">
                        <div class="table-responsive">
                            <table class="table table-striped table-hover">
                                <thead>
                                    <tr>
                                        <th>Order ID</th>
                                        <th>Customer</th>
                                        <th>Amount</th>
                                        <th>Status</th>
                                        <th>Payment Method</th>
                                        <th>Date</th>
                                        <th>Actions</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    <% if (orders.isEmpty()) { %>
                                        <tr>
                                            <td colspan="7" class="text-center">No orders found</td>
                                        </tr>
                                    <% } else { 
                                        for (Map<String, Object> order : orders) {
                                            int orderId = (Integer) order.get("order_id");
                                            String displayName = (String) order.get("display_name");
                                            double totalAmount = (Double) order.get("total_amount");
                                            String orderStatus = (String) order.get("status");
                                            String paymentMethod = (String) order.get("payment_method");
                                            java.sql.Timestamp createdAt = (java.sql.Timestamp) order.get("created_at");
                                            
                                            java.text.SimpleDateFormat sdf = new java.text.SimpleDateFormat("MMM dd, yyyy HH:mm");
                                            String formattedDate = sdf.format(createdAt);
                                            String badgeColor = getStatusBadgeColor(orderStatus);
                                    %>
                                        <tr>
                                            <td>#<%= orderId %></td>
                                            <td><%= displayName != null ? displayName : "Guest" %></td>
                                            <td>₹<%= String.format("%.2f", totalAmount) %></td>
                                            <td>
                                                <span class="badge bg-<%= badgeColor %>">
                                                    <%= orderStatus != null ? orderStatus.substring(0, 1).toUpperCase() + orderStatus.substring(1) : "Unknown" %>
                                                </span>
                                            </td>
                                            <td><%= paymentMethod != null ? paymentMethod : "" %></td>
                                            <td><%= formattedDate %></td>
                                            <td>
                                                <button type="button" class="btn btn-sm btn-primary view-order" data-bs-toggle="modal" data-bs-target="#viewOrderModal" data-order-id="<%= orderId %>">
                                                    <i class="bi bi-eye"></i>
                                                </button>
                                                <button type="button" class="btn btn-sm btn-warning edit-order" data-bs-toggle="modal" data-bs-target="#editOrderModal" 
                                                    data-order-id="<%= orderId %>"
                                                    data-status="<%= orderStatus %>"
                                                    data-payment="<%= paymentMethod %>">
                                                    <i class="bi bi-pencil"></i>
                                                </button>
                                            </td>
                                        </tr>
                                    <% } } %>
                                </tbody>
                            </table>
                        </div>
                        
                        <!-- Pagination -->
                        <% if (totalPages > 1) { %>
                            <nav aria-label="Page navigation" class="mt-4">
                                <ul class="pagination justify-content-center">
                                    <li class="page-item <%= currentPage <= 1 ? "disabled" : "" %>">
                                        <a class="page-link" href="?status=<%= statusFilter %>&date_from=<%= dateFrom %>&date_to=<%= dateTo %>&search=<%= search %>&page=<%= currentPage - 1 %>">Previous</a>
                                    </li>
                                    
                                    <% for (int i = 1; i <= totalPages; i++) { %>
                                        <li class="page-item <%= i == currentPage ? "active" : "" %>">
                                            <a class="page-link" href="?status=<%= statusFilter %>&date_from=<%= dateFrom %>&date_to=<%= dateTo %>&search=<%= search %>&page=<%= i %>"><%= i %></a>
                                        </li>
                                    <% } %>
                                    
                                    <li class="page-item <%= currentPage >= totalPages ? "disabled" : "" %>">
                                        <a class="page-link" href="?status=<%= statusFilter %>&date_from=<%= dateFrom %>&date_to=<%= dateTo %>&search=<%= search %>&page=<%= currentPage + 1 %>">Next</a>
                                    </li>
                                </ul>
                            </nav>
                        <% } %>
                    </div>
                </div>
            </main>
        </div>
    </div>
    
    <!-- View Order Modal -->
    <div class="modal fade" id="viewOrderModal" tabindex="-1" aria-labelledby="viewOrderModalLabel" aria-hidden="true">
        <div class="modal-dialog modal-lg">
            <div class="modal-content">
                <div class="modal-header">
                    <h5 class="modal-title" id="viewOrderModalLabel">Order Details</h5>
                    <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
                </div>
                <div class="modal-body">
                    <div id="orderDetails">Loading...</div>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Close</button>
                </div>
            </div>
        </div>
    </div>
    
    <!-- Edit Order Modal -->
    <div class="modal fade" id="editOrderModal" tabindex="-1" aria-labelledby="editOrderModalLabel" aria-hidden="true">
        <div class="modal-dialog">
            <div class="modal-content">
                <div class="modal-header">
                    <h5 class="modal-title" id="editOrderModalLabel">Update Order Status</h5>
                    <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
                </div>
                <form method="post" action="orders.jsp">
                    <div class="modal-body">
                        <input type="hidden" name="order_id" id="edit-order-id">
                        <input type="hidden" name="update_order" value="1">
                        
                        <div class="mb-3">
                            <label class="form-label">Order Status</label>
                            <select name="status" id="edit-order-status" class="form-select" required>
                                <option value="pending">Pending</option>
                                <option value="processing">Processing</option>
                                <option value="delivered">Delivered</option>
                                <option value="cancelled">Cancelled</option>
                            </select>
                        </div>
                        
                        <div class="mb-3">
                            <label class="form-label">Payment Method</label>
                            <select name="payment_method" id="edit-payment-method" class="form-select" required>
                                <option value="cash on delivery">Cash on Delivery</option>
                                <option value="credit card">Credit Card</option>
                                <option value="debit card">Debit Card</option>
                                <option value="upi">UPI</option>
                                <option value="wallet">Wallet</option>
                            </select>
                        </div>
                    </div>
                    <div class="modal-footer">
                        <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Cancel</button>
                        <button type="submit" class="btn btn-primary">Update Order</button>
                    </div>
                </form>
            </div>
        </div>
    </div>
    
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
    <script>
        document.addEventListener('DOMContentLoaded', function() {
            // View Order Details
            const viewButtons = document.querySelectorAll('.view-order');
            viewButtons.forEach(button => {
                button.addEventListener('click', function() {
                    const orderId = this.getAttribute('data-order-id');
                    const orderDetails = document.getElementById('orderDetails');
                    orderDetails.innerHTML = 'Loading...';
                    
                    // Fetch order details via AJAX
                    fetch(`get_order_details.jsp?order_id=${orderId}`)
                        .then(response => response.text())
                        .then(data => {
                            orderDetails.innerHTML = data;
                        })
                        .catch(error => {
                            orderDetails.innerHTML = 'Error loading order details.';
                            console.error('Error:', error);
                        });
                });
            });
            
            // Edit Order
            const editButtons = document.querySelectorAll('.edit-order');
            editButtons.forEach(button => {
                button.addEventListener('click', function() {
                    const orderId = this.getAttribute('data-order-id');
                    const status = this.getAttribute('data-status');
                    const payment = this.getAttribute('data-payment');
                    
                    document.getElementById('edit-order-id').value = orderId;
                    document.getElementById('edit-order-status').value = status;
                    document.getElementById('edit-payment-method').value = payment;
                    
                    document.getElementById('editOrderModalLabel').textContent = `Update Order #${orderId}`;
                });
            });
        });
    </script>
</body>
</html>
<%!
    // Helper method for status badge color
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
