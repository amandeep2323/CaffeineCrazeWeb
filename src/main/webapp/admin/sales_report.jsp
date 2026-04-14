<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*, java.time.LocalDate, com.mycompany.caffeinecrazeweb.DBConnection" %>
<%
    String contextPath = request.getContextPath();
    Boolean isAdmin = (Boolean) session.getAttribute("isAdmin");
    if (isAdmin == null || !isAdmin) {
        response.sendRedirect(contextPath + "/auth/login.jsp");
        return;
    }

    String fromParam = request.getParameter("date_from");
    String toParam = request.getParameter("date_to");

    LocalDate today = LocalDate.now();
    String dateFrom = (fromParam == null || fromParam.trim().isEmpty()) ? today.minusDays(30).toString() : fromParam.trim();
    String dateTo = (toParam == null || toParam.trim().isEmpty()) ? today.toString() : toParam.trim();

    List<Map<String, Object>> dailySales = new ArrayList<>();
    List<Map<String, Object>> paymentTotals = new ArrayList<>();
    double rangeRevenue = 0;
    int rangeOrders = 0;
    String error = null;

    Connection conn = null;
    PreparedStatement pstmt = null;
    ResultSet rs = null;

    try {
        conn = DBConnection.getConnection();

        pstmt = conn.prepareStatement(
            "SELECT DATE(created_at) AS sales_date, COUNT(*) AS orders_count, COALESCE(SUM(total_amount), 0) AS revenue " +
            "FROM orders " +
            "WHERE status <> 'cancelled' AND DATE(created_at) BETWEEN ? AND ? " +
            "GROUP BY DATE(created_at) ORDER BY sales_date DESC"
        );
        pstmt.setString(1, dateFrom);
        pstmt.setString(2, dateTo);
        rs = pstmt.executeQuery();
        while (rs.next()) {
            Map<String, Object> row = new HashMap<>();
            row.put("sales_date", rs.getString("sales_date"));
            row.put("orders_count", rs.getInt("orders_count"));
            row.put("revenue", rs.getDouble("revenue"));
            dailySales.add(row);
            rangeOrders += rs.getInt("orders_count");
            rangeRevenue += rs.getDouble("revenue");
        }
        rs.close();
        pstmt.close();

        pstmt = conn.prepareStatement(
            "SELECT COALESCE(payment_method, 'unknown') AS payment_method, COUNT(*) AS orders_count, " +
            "COALESCE(SUM(total_amount), 0) AS revenue " +
            "FROM orders WHERE status <> 'cancelled' AND DATE(created_at) BETWEEN ? AND ? " +
            "GROUP BY COALESCE(payment_method, 'unknown') ORDER BY revenue DESC"
        );
        pstmt.setString(1, dateFrom);
        pstmt.setString(2, dateTo);
        rs = pstmt.executeQuery();
        while (rs.next()) {
            Map<String, Object> row = new HashMap<>();
            row.put("payment_method", rs.getString("payment_method"));
            row.put("orders_count", rs.getInt("orders_count"));
            row.put("revenue", rs.getDouble("revenue"));
            paymentTotals.add(row);
        }
        rs.close();
        pstmt.close();
    } catch (SQLException e) {
        error = "Unable to load sales report.";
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
    <title>Sales Report - Caffeine Craze Admin</title>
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
                    <h1 class="h2">Sales Report</h1>
                </div>

                <% if (error != null) { %>
                    <div class="alert alert-danger"><%= error %></div>
                <% } %>

                <div class="card mb-4">
                    <div class="card-body">
                        <form method="get" action="<%= contextPath %>/admin/sales_report.jsp" class="row g-3">
                            <div class="col-md-4">
                                <label class="form-label">Date From</label>
                                <input type="date" name="date_from" value="<%= dateFrom %>" class="form-control">
                            </div>
                            <div class="col-md-4">
                                <label class="form-label">Date To</label>
                                <input type="date" name="date_to" value="<%= dateTo %>" class="form-control">
                            </div>
                            <div class="col-md-4 d-flex align-items-end">
                                <button type="submit" class="btn btn-primary w-100">Apply</button>
                            </div>
                        </form>
                    </div>
                </div>

                <div class="row g-3 mb-4">
                    <div class="col-md-4">
                        <div class="card shadow-sm">
                            <div class="card-body">
                                <p class="text-muted mb-1">Revenue In Range</p>
                                <h4 class="mb-0">Rs <%= String.format("%.2f", rangeRevenue) %></h4>
                            </div>
                        </div>
                    </div>
                    <div class="col-md-4">
                        <div class="card shadow-sm">
                            <div class="card-body">
                                <p class="text-muted mb-1">Orders In Range</p>
                                <h4 class="mb-0"><%= rangeOrders %></h4>
                            </div>
                        </div>
                    </div>
                    <div class="col-md-4">
                        <div class="card shadow-sm">
                            <div class="card-body">
                                <p class="text-muted mb-1">Average Order Value</p>
                                <h4 class="mb-0">Rs <%= rangeOrders > 0 ? String.format("%.2f", (rangeRevenue / rangeOrders)) : "0.00" %></h4>
                            </div>
                        </div>
                    </div>
                </div>

                <div class="card mb-4">
                    <div class="card-header"><h5 class="mb-0">Day-wise Sales</h5></div>
                    <div class="card-body table-responsive">
                        <table class="table table-striped table-hover">
                            <thead>
                                <tr>
                                    <th>Date</th>
                                    <th>Orders</th>
                                    <th>Revenue</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% if (dailySales.isEmpty()) { %>
                                    <tr><td colspan="3" class="text-center">No data found for the selected date range.</td></tr>
                                <% } else { %>
                                    <% for (Map<String, Object> row : dailySales) { %>
                                        <tr>
                                            <td><%= row.get("sales_date") %></td>
                                            <td><%= row.get("orders_count") %></td>
                                            <td>Rs <%= String.format("%.2f", (Double) row.get("revenue")) %></td>
                                        </tr>
                                    <% } %>
                                <% } %>
                            </tbody>
                        </table>
                    </div>
                </div>

                <div class="card">
                    <div class="card-header"><h5 class="mb-0">Payment Method Breakdown</h5></div>
                    <div class="card-body table-responsive">
                        <table class="table table-striped table-hover">
                            <thead>
                                <tr>
                                    <th>Payment Method</th>
                                    <th>Orders</th>
                                    <th>Revenue</th>
                                </tr>
                            </thead>
                            <tbody>
                                <% if (paymentTotals.isEmpty()) { %>
                                    <tr><td colspan="3" class="text-center">No payment data found.</td></tr>
                                <% } else { %>
                                    <% for (Map<String, Object> row : paymentTotals) { %>
                                        <tr>
                                            <td><%= row.get("payment_method") %></td>
                                            <td><%= row.get("orders_count") %></td>
                                            <td>Rs <%= String.format("%.2f", (Double) row.get("revenue")) %></td>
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
