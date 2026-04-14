<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*, com.mycompany.caffeinecrazeweb.DBConnection" %>
<%
    String contextPath = request.getContextPath();
    Boolean isAdmin = (Boolean) session.getAttribute("isAdmin");
    if (isAdmin == null || !isAdmin) {
        response.sendRedirect(contextPath + "/auth/login.jsp");
        return;
    }

    int totalOrders = 0;
    int pendingOrders = 0;
    int processingOrders = 0;
    int deliveredOrders = 0;
    int cancelledOrders = 0;
    double totalRevenue = 0;
    List<Map<String, Object>> topProducts = new ArrayList<>();
    String error = null;

    Connection conn = null;
    PreparedStatement pstmt = null;
    ResultSet rs = null;

    try {
        conn = DBConnection.getConnection();

        pstmt = conn.prepareStatement(
            "SELECT " +
            "COUNT(*) AS total_orders, " +
            "SUM(CASE WHEN status = 'pending' THEN 1 ELSE 0 END) AS pending_orders, " +
            "SUM(CASE WHEN status = 'processing' THEN 1 ELSE 0 END) AS processing_orders, " +
            "SUM(CASE WHEN status = 'delivered' THEN 1 ELSE 0 END) AS delivered_orders, " +
            "SUM(CASE WHEN status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled_orders, " +
            "COALESCE(SUM(CASE WHEN status <> 'cancelled' THEN total_amount ELSE 0 END), 0) AS total_revenue " +
            "FROM orders"
        );
        rs = pstmt.executeQuery();
        if (rs.next()) {
            totalOrders = rs.getInt("total_orders");
            pendingOrders = rs.getInt("pending_orders");
            processingOrders = rs.getInt("processing_orders");
            deliveredOrders = rs.getInt("delivered_orders");
            cancelledOrders = rs.getInt("cancelled_orders");
            totalRevenue = rs.getDouble("total_revenue");
        }
        rs.close();
        pstmt.close();

        pstmt = conn.prepareStatement(
            "SELECT p.name, SUM(oi.quantity) AS qty_sold, COALESCE(SUM(oi.quantity * oi.price), 0) AS sales_value " +
            "FROM order_items oi " +
            "JOIN orders o ON o.order_id = oi.order_id " +
            "JOIN products p ON p.product_id = oi.product_id " +
            "WHERE o.status <> 'cancelled' " +
            "GROUP BY p.product_id, p.name " +
            "ORDER BY qty_sold DESC LIMIT 10"
        );
        rs = pstmt.executeQuery();
        while (rs.next()) {
            Map<String, Object> row = new HashMap<>();
            row.put("name", rs.getString("name"));
            row.put("qty_sold", rs.getInt("qty_sold"));
            row.put("sales_value", rs.getDouble("sales_value"));
            topProducts.add(row);
        }
        rs.close();
        pstmt.close();
    } catch (SQLException e) {
        error = "Unable to load analytics data.";
        e.printStackTrace();
    } finally {
        if (rs != null) try { rs.close(); } catch (SQLException e) {}
        if (pstmt != null) try { pstmt.close(); } catch (SQLException e) {}
        if (conn != null) try { conn.close(); } catch (SQLException e) {}
    }

    double pendingPct = totalOrders > 0 ? (pendingOrders * 100.0 / totalOrders) : 0;
    double processingPct = totalOrders > 0 ? (processingOrders * 100.0 / totalOrders) : 0;
    double deliveredPct = totalOrders > 0 ? (deliveredOrders * 100.0 / totalOrders) : 0;
    double cancelledPct = totalOrders > 0 ? (cancelledOrders * 100.0 / totalOrders) : 0;
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Analytics - Caffeine Craze Admin</title>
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
                <div class="d-flex justify-content-between align-items-center pt-3 pb-2 mb-3 border-bottom">
                    <h1 class="h2">Analytics</h1>
                </div>

                <% if (error != null) { %>
                    <div class="alert alert-danger"><%= error %></div>
                <% } %>

                <div class="row g-3 mb-4">
                    <div class="col-md-4">
                        <div class="card shadow-sm">
                            <div class="card-body">
                                <p class="text-muted mb-1">Total Orders</p>
                                <h4 class="mb-0"><%= totalOrders %></h4>
                            </div>
                        </div>
                    </div>
                    <div class="col-md-4">
                        <div class="card shadow-sm">
                            <div class="card-body">
                                <p class="text-muted mb-1">Delivered Orders</p>
                                <h4 class="mb-0"><%= deliveredOrders %></h4>
                            </div>
                        </div>
                    </div>
                    <div class="col-md-4">
                        <div class="card shadow-sm">
                            <div class="card-body">
                                <p class="text-muted mb-1">Revenue (Excluding Cancelled)</p>
                                <h4 class="mb-0">Rs <%= String.format("%.2f", totalRevenue) %></h4>
                            </div>
                        </div>
                    </div>
                </div>

                <div class="card mb-4">
                    <div class="card-header"><h5 class="mb-0">Order Status Distribution</h5></div>
                    <div class="card-body">
                        <p class="mb-2">Pending (<%= pendingOrders %>)</p>
                        <div class="progress mb-3" style="height: 10px;"><div class="progress-bar bg-warning" style="width: <%= String.format("%.2f", pendingPct) %>%;"></div></div>

                        <p class="mb-2">Processing (<%= processingOrders %>)</p>
                        <div class="progress mb-3" style="height: 10px;"><div class="progress-bar bg-info" style="width: <%= String.format("%.2f", processingPct) %>%;"></div></div>

                        <p class="mb-2">Delivered (<%= deliveredOrders %>)</p>
                        <div class="progress mb-3" style="height: 10px;"><div class="progress-bar bg-success" style="width: <%= String.format("%.2f", deliveredPct) %>%;"></div></div>

                        <p class="mb-2">Cancelled (<%= cancelledOrders %>)</p>
                        <div class="progress" style="height: 10px;"><div class="progress-bar bg-danger" style="width: <%= String.format("%.2f", cancelledPct) %>%;"></div></div>
                    </div>
                </div>

                <div class="card">
                    <div class="card-header"><h5 class="mb-0">Top Selling Products</h5></div>
                    <div class="card-body table-responsive">
                        <table class="table table-striped table-hover">
                            <thead>
                                <tr>
                                    <th>Product</th>
                                    <th>Units Sold</th>
                                    <th>Sales Value</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% if (topProducts.isEmpty()) { %>
                                    <tr><td colspan="3" class="text-center">No product analytics available yet.</td></tr>
                                <% } else { %>
                                    <% for (Map<String, Object> row : topProducts) { %>
                                        <tr>
                                            <td><%= row.get("name") %></td>
                                            <td><%= row.get("qty_sold") %></td>
                                            <td>Rs <%= String.format("%.2f", (Double) row.get("sales_value")) %></td>
                                        </tr>
                                    <% } %>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>
            </main>
        </div>
    </div>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>
