<%
    String contextPath = request.getContextPath();
    String displayName = (String) session.getAttribute("displayName");
    if (displayName == null) displayName = "Admin";
%>
<header class="navbar navbar-dark sticky-top bg-dark flex-md-nowrap p-0 shadow">
    <a class="navbar-brand col-md-3 col-lg-2 me-0 px-3" href="<%= contextPath %>/admin/index.jsp">
        <img src="<%= contextPath %>/images/Cafe-logo.png" alt="Cafe Logo" width="30" height="30" class="d-inline-block align-text-top me-2">
        Caffeine Craze Admin
    </a>
    <button class="navbar-toggler position-absolute d-md-none collapsed" type="button" data-bs-toggle="collapse" data-bs-target="#sidebarMenu" aria-controls="sidebarMenu" aria-expanded="false" aria-label="Toggle navigation">
        <span class="navbar-toggler-icon"></span>
    </button>
    <div class="w-100"></div>
    <div class="navbar-nav">
        <div class="nav-item text-nowrap d-flex align-items-center">
            <span class="nav-link px-3 text-white">Welcome, <%= displayName %></span>
            <a class="nav-link px-3" href="<%= contextPath %>/index.jsp" target="_blank">View Site</a>
            <a class="nav-link px-3" href="<%= contextPath %>/logout.jsp">Sign out</a>
        </div>
    </div>
</header>
