<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ page import="java.sql.*" %>
<%@ page import="java.util.*" %>
<%@ page import="java.math.BigDecimal" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%
    String contextPath = request.getContextPath();
    
    // Products list
    List<Map<String, Object>> products = new ArrayList<>();
    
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
        
        // Get all products ordered by category and name
        stmt = conn.prepareStatement("SELECT * FROM products ORDER BY category, name");
        rs = stmt.executeQuery();
        
        while (rs.next()) {
            Map<String, Object> product = new HashMap<>();
            product.put("productId", rs.getInt("product_id"));
            product.put("name", rs.getString("name"));
            product.put("description", rs.getString("description"));
            product.put("price", rs.getBigDecimal("price"));
            product.put("imageUrl", rs.getString("image_url"));
            product.put("category", rs.getString("category"));
            products.add(product);
        }
    } catch (Exception e) {
        e.printStackTrace();
    } finally {
        if (rs != null) try { rs.close(); } catch (SQLException e) {}
        if (stmt != null) try { stmt.close(); } catch (SQLException e) {}
        if (conn != null) try { conn.close(); } catch (SQLException e) {}
    }
    
    request.setAttribute("products", products);
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Menu - Caffeine Craze</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://fonts.googleapis.com/css2?family=Dancing+Script:wght@400..700&family=Edu+AU+VIC+WA+NT+Hand:wght@400..700&display=swap" rel="stylesheet">
    <link href="<%= contextPath %>/css/style.css" rel="stylesheet">
    <link href="<%= contextPath %>/css/cart.css" rel="stylesheet">
    <style>
        .menu-container {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
            gap: 20px;
            padding: 20px;
        }
        .menu-item {
            position: relative;
            display: flex;
            align-items: center;
            width: 400px;
            height: 150px;
            padding: 15px;
            border-radius: 15px;
            background: rgba(255, 255, 255, 0.9);
            box-shadow: 2px 2px 10px rgba(0, 0, 0, 0.2);
            backdrop-filter: blur(5px);
            text-align: center;
        }
        .menu-item img {
            margin-top: 15px;
            width: 130px !important;
            height: 130px !important;
            object-fit: cover;
            border-radius: 50%;
            border: 2px solid black;
            margin-bottom: 15px;
            transition: opacity 0.3s;
        }
        .product-info {
            display: flex;
            flex-direction: column;
            align-items: center;
            text-align: center;
            width: 100%;
        }
        .product-name {
            margin-top: 15px;
            font-size: 18px;
            font-weight: bold;
        }
        .star-rating {
            font-size: 15px;
            font-weight: bold;
            margin-top: 5px;
        }
        .price {
            font-size: 22px;
            font-weight: bold;
            color: black;
            margin-top: 20px;
        }
        .hover-content {
            position: absolute;
            top: 0;
            left: 0;
            width: 100%;
            height: 100%;
            background: rgba(255, 255, 255, 0.95);
            display: flex;
            flex-direction: column;
            align-items: center;
            justify-content: center;
            text-align: center;
            padding: 10px;
            border-radius: 15px;
            opacity: 0;
            transition: opacity 0.3s ease-in-out;
        }
        .menu-item:hover .hover-content {
            opacity: 1;
        }
    </style>
</head>
<body>
    <jsp:include page="includes/header.jsp" />

    <div class="container mt-5">
        <h1 class="heading text-center mb-4">Our Menu</h1>
        <div class="menu-container">
            <% for (Map<String, Object> product : products) { 
                BigDecimal price = (BigDecimal) product.get("price");
                String formattedPrice = price.setScale(0, java.math.RoundingMode.HALF_UP).toString();
            %>
            <div class="menu-item" data-id="<%= product.get("productId") %>">
                <img src="<%= contextPath %>/images/<%= product.get("imageUrl") %>" alt="<%= product.get("name") %>">
                <div class="product-info">
                    <h5 class="product-name"><%= product.get("name") %></h5>
                    <div class="star-rating">★★★★☆ (4/5)</div>
                    <p class="price">₹<%= formattedPrice %></p>
                </div>
                
                <div class="hover-content">
                    <p><%= product.get("description") %></p>
                    <button class="btn btn-primary add-to-cart">Add to Cart</button>
                </div>
            </div>
            <% } %>
        </div>
    </div>
    
    <jsp:include page="includes/footer.jsp" />
    
    <script>
        document.addEventListener("DOMContentLoaded", () => {
            document.querySelectorAll(".add-to-cart").forEach((button) => {
                button.addEventListener("click", (event) => {
                    const menuItem = event.target.closest(".menu-item");
                    
                    // Get product ID from data attribute
                    const id = parseInt(menuItem.dataset.id);
                    if (isNaN(id) || id <= 0) {
                        console.error('Invalid product ID:', menuItem.dataset.id);
                        alert('Unable to add item to cart. Invalid product ID.');
                        return;
                    }
                    
                    // Get product name from h5 element
                    const nameElement = menuItem.querySelector("h5.product-name") || menuItem.querySelector("h5");
                    const name = nameElement ? nameElement.textContent.trim() : '';
                    if (!name) {
                        console.error('Product name not found');
                        alert('Unable to add item to cart. Product name not found.');
                        return;
                    }
                    
                    // Get price from price element
                    const priceElement = menuItem.querySelector(".price");
                    const priceText = priceElement ? priceElement.textContent : '';
                    const price = parseFloat(priceText.replace('₹', '').replace(',', '').trim());
                    if (isNaN(price) || price <= 0) {
                        console.error('Invalid price:', priceText);
                        alert('Unable to add item to cart. Invalid price.');
                        return;
                    }
                    
                    // Get image URL
                    const imgElement = menuItem.querySelector("img");
                    let imageSrc = 'default.jpg';
                    if (imgElement && imgElement.src) {
                        const srcParts = imgElement.src.split('/images/');
                        if (srcParts.length > 1) {
                            imageSrc = srcParts[srcParts.length - 1];
                        }
                    }
                    
                    console.log('Adding to cart:', { id, name, price, image: imageSrc });
                    
                    CartManager.addItem({ id, name, price, image: imageSrc, quantity: 1 });
                    CartManager.showNotification(`${name} added to cart!`);
                });
            });
        });
    </script>
</body>
</html>
