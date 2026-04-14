<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ page import="java.sql.*" %>
<%@ page import="java.util.*" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%
    String contextPath = request.getContextPath();
    
    // Featured products list
    List<Map<String, Object>> featuredProducts = new ArrayList<>();
    
    // Database connection
    Connection conn = null;
    PreparedStatement stmt = null;
    ResultSet rs = null;
    
    try {
        Class.forName("com.mysql.cj.jdbc.Driver");
        conn = DriverManager.getConnection(
            "jdbc:mysql://localhost:3306/caffeine_craze?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC",
            "root", ""
        );
        
        // Get featured products (first 3)
        stmt = conn.prepareStatement("SELECT * FROM products LIMIT 3");
        rs = stmt.executeQuery();
        
        while (rs.next()) {
            Map<String, Object> product = new HashMap<>();
            product.put("productId", rs.getInt("product_id"));
            product.put("name", rs.getString("name"));
            product.put("description", rs.getString("description"));
            product.put("price", rs.getBigDecimal("price"));
            product.put("imageUrl", rs.getString("image_url"));
            product.put("category", rs.getString("category"));
            featuredProducts.add(product);
        }
    } catch (Exception e) {
        e.printStackTrace();
    } finally {
        if (rs != null) try { rs.close(); } catch (SQLException e) {}
        if (stmt != null) try { stmt.close(); } catch (SQLException e) {}
        if (conn != null) try { conn.close(); } catch (SQLException e) {}
    }
    
    // Images for best sellers section
    String[] bestSellerImages = {"java_chip.jpg", "spinach_corn.jpg", "double_choc.jpg"};
    request.setAttribute("featuredProducts", featuredProducts);
    request.setAttribute("bestSellerImages", bestSellerImages);
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Caffeine Craze - Coffee Shop</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://fonts.googleapis.com/css2?family=Dancing+Script:wght@400..700&family=Edu+AU+VIC+WA+NT+Hand:wght@400..700&display=swap" rel="stylesheet">
    <link href="<%= contextPath %>/css/style.css" rel="stylesheet">
</head>
<body>
    <jsp:include page="includes/header.jsp" />
    
    <!-- Marquee -->
    <div class="marquee">
        <marquee>
            Our smooth signature Espresso Roast with rich flavor and caramelly sweetness is now available at just ₹300
        </marquee>
    </div>

    <!-- About Us Section -->
    <div class="about-us-container">
        <div class="container">
            <div class="row align-items-center">
                <div class="col-md-6">
                    <img src="<%= contextPath %>/images/this.jpg" alt="Caffeine Craze Interior" class="img-fluid rounded" width="450px" height="400px">
                </div>
                <div class="col-md-6">
                    <div class="big">
                        <h2 class="about-us-heading">About Caffeine Craze</h2>
                        <p class="about-us-text">
                            Welcome to Caffeine Craze, where passion meets perfection in every cup. Since 2010, we've been crafting exquisite coffee experiences for our community. Our cozy atmosphere, friendly staff, and commitment to quality make us more than just a café – we're your home away from home.
                        </p>
                        <p class="about-us-text">
                            Using ethically sourced beans and time-honored brewing techniques, we ensure each sip tells a story of dedication and flavor. Join us for a taste of warmth, comfort, and unparalleled coffee craftsmanship.
                        </p>
                    </div>
                </div>
            </div>
        </div>
    </div>
    
    <!-- Premier Picks Section -->
    <div class="premier-picks-container">
        <p class="heading">Our Best Sellers</p>
        <div class="container">
            <div class="row">
                <% 
                    int index = 0;
                    for (Map<String, Object> product : featuredProducts) {
                        String imgFile = bestSellerImages[index % bestSellerImages.length];
                %>
                    <div class="col-md-4 mb-4">
                        <div class="menu-item">
                            <img src="<%= contextPath %>/images/<%= imgFile %>" alt="<%= product.get("name") %>" class="img-fluid">
                            <span><%= product.get("name") %></span>
                        </div>
                    </div>
                <%
                        index++;
                    }
                %>
            </div>
        </div>
    </div>
    
    <div class="explore-menu-button">
        <a href="<%= contextPath %>/menu.jsp" class="btn btn-primary">
            <img src="<%= contextPath %>/images/arrow.png" alt="Arrow" class="arrow-icon">
            Explore the Menu
        </a>
    </div>
    
    <jsp:include page="includes/footer.jsp" />
</body>
</html>
