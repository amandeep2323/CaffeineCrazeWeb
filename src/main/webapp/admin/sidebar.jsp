<%
    String contextPath = request.getContextPath();
    String currentPage = request.getRequestURI();
%>
<nav id="sidebarMenu" class="col-md-3 col-lg-2 d-md-block bg-light sidebar collapse">
    <div class="position-sticky pt-3">
        <ul class="nav flex-column">
            <li class="nav-item">
                <a class="nav-link <%= currentPage.endsWith("index.jsp") ? "active" : "" %>" href="<%= contextPath %>/admin/index.jsp">
                    <i class="bi bi-speedometer2 me-2"></i>
                    Dashboard
                </a>
            </li>
            <li class="nav-item">
                <a class="nav-link <%= currentPage.endsWith("orders.jsp") ? "active" : "" %>" href="<%= contextPath %>/admin/orders.jsp">
                    <i class="bi bi-cart me-2"></i>
                    Orders
                </a>
            </li>
            <li class="nav-item">
                <a class="nav-link <%= currentPage.endsWith("products.jsp") ? "active" : "" %>" href="<%= contextPath %>/admin/products.jsp">
                    <i class="bi bi-cup-hot me-2"></i>
                    Products
                </a>
            </li>
            <li class="nav-item">
                <a class="nav-link <%= currentPage.endsWith("users.jsp") ? "active" : "" %>" href="<%= contextPath %>/admin/users.jsp">
                    <i class="bi bi-people me-2"></i>
                    Users
                </a>
            </li>
        </ul>
        
        <h6 class="sidebar-heading d-flex justify-content-between align-items-center px-3 mt-4 mb-1 text-muted">
            <span>Reports</span>
        </h6>
        <ul class="nav flex-column mb-2">
            <li class="nav-item">
                <a class="nav-link <%= currentPage.endsWith("reports.jsp") ? "active" : "" %>" href="<%= contextPath %>/admin/reports.jsp">
                    <i class="bi bi-files me-2"></i>
                    Reports
                </a>
            </li>
            <li class="nav-item">
                <a class="nav-link <%= currentPage.endsWith("sales_report.jsp") ? "active" : "" %>" href="<%= contextPath %>/admin/sales_report.jsp">
                    <i class="bi bi-file-earmark-text me-2"></i>
                    Sales Report
                </a>
            </li>
            <li class="nav-item">
                <a class="nav-link <%= currentPage.endsWith("analytics.jsp") ? "active" : "" %>" href="<%= contextPath %>/admin/analytics.jsp">
                    <i class="bi bi-graph-up me-2"></i>
                    Analytics
                </a>
            </li>
        </ul>
    </div>
</nav>
