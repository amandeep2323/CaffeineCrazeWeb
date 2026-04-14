<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, com.mycompany.caffeinecrazeweb.DBConnection" %>
<%
    String contextPath = request.getContextPath();
    Boolean isAdmin = (Boolean) session.getAttribute("isAdmin");
    if (isAdmin == null || !isAdmin) {
        response.sendRedirect(contextPath + "/auth/login.jsp");
        return;
    }

    double totalRevenue = 0;
    int totalOrders = 0;
    double avgTicket = 0;
    double thisMonthRevenue = 0;
    String error = null;

    Connection conn = null;
    PreparedStatement pstmt = null;
    ResultSet rs = null;

    try {
        conn = DBConnection.getConnection();

        pstmt = conn.prepareStatement(
            "SELECT COUNT(*) AS total_orders, " +
            "COALESCE(SUM(total_amount), 0) AS total_revenue, " +
            "COALESCE(AVG(total_amount), 0) AS avg_ticket " +
            "FROM orders WHERE status <> 'cancelled'"
        );
        rs = pstmt.executeQuery();
        if (rs.next()) {
            totalOrders = rs.getInt("total_orders");
            totalRevenue = rs.getDouble("total_revenue");
            avgTicket = rs.getDouble("avg_ticket");
        }
        rs.close();
        pstmt.close();

        pstmt = conn.prepareStatement(
            "SELECT COALESCE(SUM(total_amount), 0) AS month_revenue " +
            "FROM orders " +
            "WHERE status <> 'cancelled' AND DATE_FORMAT(created_at, '%Y-%m') = DATE_FORMAT(CURDATE(), '%Y-%m')"
        );
        rs = pstmt.executeQuery();
        if (rs.next()) {
            thisMonthRevenue = rs.getDouble("month_revenue");
        }
        rs.close();
        pstmt.close();
    } catch (SQLException e) {
        error = "Unable to load reports summary.";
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
    <title>Reports - Caffeine Craze Admin</title>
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
                    <h1 class="h2">Reports</h1>
                </div>

                <% if (error != null) { %>
                    <div class="alert alert-danger"><%= error %></div>
                <% } %>

                <div class="row g-3 mb-4">
                    <div class="col-md-3">
                        <div class="card shadow-sm">
                            <div class="card-body">
                                <p class="text-muted mb-1">Total Revenue</p>
                                <h4 class="mb-0">Rs <%= String.format("%.2f", totalRevenue) %></h4>
                            </div>
                        </div>
                    </div>
                    <div class="col-md-3">
                        <div class="card shadow-sm">
                            <div class="card-body">
                                <p class="text-muted mb-1">This Month Revenue</p>
                                <h4 class="mb-0">Rs <%= String.format("%.2f", thisMonthRevenue) %></h4>
                            </div>
                        </div>
                    </div>
                    <div class="col-md-3">
                        <div class="card shadow-sm">
                            <div class="card-body">
                                <p class="text-muted mb-1">Completed Orders</p>
                                <h4 class="mb-0"><%= totalOrders %></h4>
                            </div>
                        </div>
                    </div>
                    <div class="col-md-3">
                        <div class="card shadow-sm">
                            <div class="card-body">
                                <p class="text-muted mb-1">Average Ticket</p>
                                <h4 class="mb-0">Rs <%= String.format("%.2f", avgTicket) %></h4>
                            </div>
                        </div>
                    </div>
                </div>

                <div class="row g-3">
                    <div class="col-md-6">
                        <div class="card h-100 shadow-sm">
                            <div class="card-body d-flex flex-column">
                                <h5 class="card-title">Sales Report</h5>
                                <p class="text-muted flex-grow-1">View day-wise revenue, order volume, and payment channel totals by date range.</p>
                                <a class="btn btn-primary" href="<%= contextPath %>/admin/sales_report.jsp">Open Sales Report</a>
                            </div>
                        </div>
                    </div>
                    <div class="col-md-6">
                        <div class="card h-100 shadow-sm">
                            <div class="card-body d-flex flex-column">
                                <h5 class="card-title">Analytics</h5>
                                <p class="text-muted flex-grow-1">Track order-status distribution and top-selling products from placed orders.</p>
                                <a class="btn btn-primary" href="<%= contextPath %>/admin/analytics.jsp">Open Analytics</a>
                            </div>
                        </div>
                    </div>
                </div>
            </main>
        </div>
    </div>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
</body>
</html>
