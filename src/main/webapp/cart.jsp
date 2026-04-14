<%@ page contentType="text/html;charset=UTF-8" language="java" isELIgnored="true" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ page import="java.sql.*, java.util.*, com.mycompany.caffeinecrazeweb.DBConnection" %>
<%
    String contextPath = request.getContextPath();
    response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
    response.setHeader("Pragma", "no-cache");
    response.setDateHeader("Expires", 0);
    
    // Check if user is logged in
    Boolean isLoggedIn = session.getAttribute("userId") != null;
    String displayName = (String) session.getAttribute("displayName");
    String phoneNumber = (String) session.getAttribute("phoneNumber");

    Map<Integer, Map<String, Object>> productCatalog = new LinkedHashMap<>();
    Connection catalogConn = null;
    PreparedStatement catalogStmt = null;
    ResultSet catalogRs = null;
    try {
        catalogConn = DBConnection.getConnection();
        catalogStmt = catalogConn.prepareStatement(
            "SELECT product_id, name, price, image_url FROM products"
        );
        catalogRs = catalogStmt.executeQuery();
        while (catalogRs.next()) {
            Map<String, Object> product = new HashMap<>();
            product.put("name", catalogRs.getString("name"));
            product.put("price", catalogRs.getDouble("price"));
            product.put("image", catalogRs.getString("image_url"));
            productCatalog.put(catalogRs.getInt("product_id"), product);
        }
    } catch (SQLException e) {
        e.printStackTrace();
    } finally {
        if (catalogRs != null) try { catalogRs.close(); } catch (SQLException e) {}
        if (catalogStmt != null) try { catalogStmt.close(); } catch (SQLException e) {}
        if (catalogConn != null) try { catalogConn.close(); } catch (SQLException e) {}
    }
%>
<%!
    private String escapeForJs(String value) {
        if (value == null) {
            return "";
        }
        return value.replace("\\", "\\\\")
                    .replace("\"", "\\\"")
                    .replace("\n", "\\n")
                    .replace("\r", "\\r")
                    .replace("</", "<\\/");
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Your Cart - Caffeine Craze</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://fonts.googleapis.com/css2?family=Dancing+Script:wght@400..700&family=Edu+AU+VIC+WA+NT+Hand:wght@400..700&display=swap" rel="stylesheet">
    <link href="<%= contextPath %>/css/style.css" rel="stylesheet">
    <link href="<%= contextPath %>/css/cart.css" rel="stylesheet">
    <link href="<%= contextPath %>/css/order-styles.css" rel="stylesheet">
    <style>
        .container {
            margin-top: 50px;
            padding: 20px;
        }
        .heading {
            font-family: 'Dancing Script', cursive;
            font-size: 36px;
            color: rgb(120, 50, 50);
            text-align: center;
            margin-bottom: 40px;
        }
        .cart-summary {
            position: sticky;
            top: 80px;
            background-color: rgb(254, 254, 254, 0.5);
            padding: 20px;
            border-radius: 8px;
            box-shadow: 0 4px 10px rgba(0, 0, 0, 0.1);
            z-index: 1;
        }
        .item-price {
            font-weight: bold;
            color: rgb(120, 50, 50);
        }
        .btn {
            border-radius: 5px;
            padding: 10px 25px;
            font-size: 16px;
        }
        .btn-primary {
            background-color: rgb(120, 50, 50);
            border: none;
        }
        .btn-primary:hover {
            background-color: rgb(90, 30, 30);
        }
        .btn-secondary {
            background-color: #f8f9fa;
            color: #333;
            border: 1px solid #ddd;
        }
        .btn-secondary:hover {
            background-color: #e9ecef;
        }
        .form-container {
            background-image: url(<%= contextPath %>/images/rose.jpg);
            background-size: cover;
            border-radius: 10px;
            padding: 20px;
            margin: 10px auto;
            max-width: 1000px;
            box-shadow: 0 0 20px rgba(0, 0, 0, 0.2);
        }
        .checkout-container .row {
            display: flex;
            justify-content: space-between;
        }
        .checkout-cart-summary {
            position: sticky;
            top: 80px;
            background-color: rgba(255, 255, 255, 0.9);
            padding: 20px;
            border-radius: 8px;
            box-shadow: 0 4px 10px rgba(0, 0, 0, 0.1);
            z-index: 10;
            max-width: 100%;
        }
    </style>
</head>
<body>
    <jsp:include page="includes/header.jsp" />

    <div class="container">
        <h1 class="heading fade-in">Your Shopping Cart</h1>
        
        <div class="form-container fade-in">
            <div class="row">
                <div class="col-md-8">
                    <div id="cart-items-container">
                        <!-- Cart items will be displayed here -->
                    </div>
                </div>
                <div class="col-md-4">
                    <div class="cart-summary">
                        <h3>Order Summary</h3>
                        <div id="cart-summary-items"></div>
                        <hr>
                        <div id="cart-total" class="h4"></div>
                        <button class="btn btn-primary w-100 mt-3" id="checkout-btn">Proceed to Checkout</button>
                        <button class="btn btn-secondary w-100 mt-3" id="continue-shopping-btn">Continue Shopping</button>
                        <button class="btn btn-outline-danger w-100 mt-2" id="clear-cart-btn" style="font-size: 14px;">Clear Cart</button>
                    </div>
                </div>
            </div>
        </div>
    </div>

    <div class="container" id="checkout-container" style="display: none;">
        <div class="row">
            <div class="col-md-8">
                <div class="form-container fade-in">
                    <h1 class="heading fade-in">Checkout</h1>
                    <div id="addressForm" class="delivery-address">
                        <h3>Delivery Address</h3>
                        <div class="address-type-selector">
                            <label>
                                <input type="radio" name="addressType" value="home" checked> Home
                            </label>
                            <label>
                                <input type="radio" name="addressType" value="office"> Office
                            </label>
                            <label>
                                <input type="radio" name="addressType" value="other"> Other
                            </label>
                        </div>
                        <form class="row g-3" id="delivery-form" action="<%= contextPath %>/process_order.jsp" method="post">
                            <div class="col-md-6">
                                <label class="form-label">Full Name</label>
                                <input type="text" class="form-control" name="fullName" required>
                            </div>
                            <div class="col-md-6">
                                <label class="form-label">Phone Number</label>
                                <input type="tel" class="form-control" name="phoneNumber" pattern="[0-9]{10}" required>
                            </div>
                            <div class="col-12">
                                <label class="form-label">Street Address</label>
                                <input type="text" class="form-control" name="streetAddress" required>
                            </div>
                            <div class="col-md-4">
                                <label class="form-label">City</label>
                                <select class="form-select" name="city" required>
                                    <option value="">Select City</option>
                                    <option>Chandigarh</option>
                                    <option>Mohali</option>
                                    <option>Panchkula</option>
                                    <option>Zirakpur</option>
                                </select>
                            </div>
                            <div class="col-md-4">
                                <label class="form-label">Area/Locality</label>
                                <input type="text" class="form-control" name="area" required>
                            </div>
                            <div class="col-md-4">
                                <label class="form-label">Pin Code</label>
                                <input type="text" class="form-control" name="pinCode" pattern="[0-9]{6}" required>
                            </div>
                            <div class="col-12">
                                <label class="form-label">Landmark (Optional)</label>
                                <input type="text" class="form-control" name="landmark">
                            </div>
                            <div class="col-12">
                                <label class="form-label">Delivery Instructions (Optional)</label>
                                <textarea class="form-control" name="instructions" rows="2" placeholder="Any specific instructions for delivery"></textarea>
                            </div>
                            
                            <!-- Hidden field for cart data -->
                            <input type="hidden" name="cart_data" id="cart_data">
                            <input type="hidden" name="cart_total" id="cart_total_input">
                            <input type="hidden" name="address_type" id="address_type" value="home">
                            
                            <div class="col-12">
                                <button type="submit" class="btn btn-primary w-100">Confirm Order</button>
                                <button type="button" class="btn btn-secondary w-100 mt-3" id="back-to-cart-btn">Back to Cart</button>
                            </div>
                        </form>
                    </div>
                </div>
            </div>
            
            <!-- Order Summary on the Right -->
            <div class="col-md-4">
                <div id="checkout-cart-summary" class="cart-summary">
                    <h3>Order Summary</h3>
                    <div id="checkout-cart-summary-items"></div>
                    <hr>
                    <div id="checkout-cart-total" class="h4"></div>
                </div>
            </div>
        </div>
    </div>

    <jsp:include page="includes/footer.jsp" />
    
    <script>
        const contextPath = '<%= contextPath %>';
        const isLoggedIn = <%= isLoggedIn %>;
        const userDisplayName = '<%= escapeForJs(displayName != null ? displayName : "") %>';
        const userPhoneNumber = '<%= escapeForJs(phoneNumber != null ? phoneNumber : "") %>';
        window.CartProductCatalog = {
            <% int productIndex = 0; for (Map.Entry<Integer, Map<String, Object>> entry : productCatalog.entrySet()) { %>
            "<%= entry.getKey() %>": {
                name: "<%= escapeForJs((String) entry.getValue().get("name")) %>",
                price: <%= ((Double) entry.getValue().get("price")) %>,
                image: "<%= escapeForJs((String) entry.getValue().get("image")) %>"
            }<%= productIndex < productCatalog.size() - 1 ? "," : "" %>
            <% productIndex++; } %>
        };
        
        document.addEventListener('DOMContentLoaded', function() {
            // Initialize cart display
            displayCart();
            
            // Event listeners
            document.getElementById('checkout-btn').addEventListener('click', function() {
                // Get cart items and validate cart total
                const cart = CartManager.getCart();
                const cartTotal = CartManager.getCartTotal();
                
                // Check if cart is empty or total is zero
                if (cart.length === 0 || cartTotal <= 0) {
                    alert('Your cart is empty. Please add items to your cart before proceeding to checkout.');
                    return;
                }

                // Check if user is logged in
                if (isLoggedIn) {
                    // User is logged in, proceed to checkout
                    // Hide Shopping Cart Section
                    document.querySelector('.container').style.display = 'none';
                    // Copy order summary from cart page to checkout page
                    document.getElementById('checkout-cart-summary-items').innerHTML =
                        document.getElementById('cart-summary-items').innerHTML;
                    document.getElementById('checkout-cart-total').innerHTML =
                        document.getElementById('cart-total').innerHTML;

                    // Show checkout container
                    document.getElementById('checkout-container').style.display = 'block';
                    
                    // Set cart data in hidden field
                    document.getElementById('cart_data').value = JSON.stringify(cart);
                    document.getElementById('cart_total_input').value = cartTotal;
                    
                    // Pre-fill user information if available
                    if (userDisplayName) {
                        document.querySelector('input[name="fullName"]').value = userDisplayName;
                    }
                    if (userPhoneNumber) {
                        document.querySelector('input[name="phoneNumber"]').value = userPhoneNumber;
                    }
                } else {
                    // User is not logged in
                    alert('Please log in to continue to checkout.');
                    window.location.href = contextPath + '/auth/login.jsp';
                }
            });
            
            document.getElementById('continue-shopping-btn').addEventListener('click', function() {
                window.location.href = contextPath + '/menu.jsp';
            });
            
            // Clear cart button
            document.getElementById('clear-cart-btn').addEventListener('click', function() {
                if (confirm('Are you sure you want to clear your cart?')) {
                    CartManager.clearCart();
                    displayCart();
                }
            });
            
            document.getElementById('back-to-cart-btn').addEventListener('click', function() {
                document.querySelector('.container').style.display = 'block';
                document.getElementById('checkout-container').style.display = 'none';
            });
            
            // Update address type hidden field when radio buttons change
            document.querySelectorAll('input[name="addressType"]').forEach(function(radio) {
                radio.addEventListener('change', function() {
                    document.getElementById('address_type').value = this.value;
                });
            });
        });
        
        // Display cart items
        function displayCart() {
            const cartItemsContainer = document.getElementById('cart-items-container');
            const cartSummaryItems = document.getElementById('cart-summary-items');
            const cartTotal = document.getElementById('cart-total');
            
            const cart = CartManager.getCart();
            
            if (cart.length === 0) {
                cartItemsContainer.innerHTML = `
                    <div class="cart-empty">
                        <h3>Your cart is empty</h3>
                        <p>Looks like you haven't added any items to your cart yet.</p>
                        <a href="${contextPath}/menu.jsp" class="btn btn-primary mt-3">Browse Menu</a>
                    </div>
                `;
                cartSummaryItems.innerHTML = '';
                cartTotal.textContent = 'Total: ₹0';
                return;
            }
            
            let cartItemsHTML = '';
            let cartSummaryHTML = '';
            let total = 0;
            
            cart.forEach(item => {
                const itemName = item.name || 'Unknown Item';
                const itemPrice = parseFloat(item.price) || 0;
                const itemQuantity = parseInt(item.quantity) || 1;
                const itemImage = String(item.image || 'default.jpg').split('/images/').pop().replace(/^\/+/, '') || 'default.jpg';
                const itemTotal = itemPrice * itemQuantity;
                total += itemTotal;
                
                cartItemsHTML += `
                    <div class="cart-item" data-id="${item.id}">
                        <img src="${contextPath}/images/${itemImage}" alt="${itemName}" style="width: 60px; height: 60px; object-fit: cover; border-radius: 8px; margin-right: 15px;" onerror="this.src='${contextPath}/images/default.jpg'">
                        <div class="cart-item-details">
                            <div class="cart-item-name">${itemName}</div>
                            <div class="cart-item-price">₹${itemPrice.toFixed(0)}</div>
                        </div>
                        <div class="cart-quantity-control">
                            <button class="cart-quantity-btn decrease-quantity" data-id="${item.id}">-</button>
                            <span class="cart-quantity-display">${itemQuantity}</span>
                            <button class="cart-quantity-btn increase-quantity" data-id="${item.id}">+</button>
                        </div>
                        <div>
                            <button class="cart-item-remove" data-id="${item.id}">Remove Item</button>
                        </div>
                    </div>
                `;
                
                cartSummaryHTML += `
                    <div class="d-flex justify-content-between mb-2">
                        <span>${itemName} x ${itemQuantity}</span>
                        <span>₹${itemTotal.toFixed(0)}</span>
                    </div>
                `;
            });
            
            cartItemsContainer.innerHTML = cartItemsHTML;
            cartSummaryItems.innerHTML = cartSummaryHTML;
            cartTotal.textContent = `Total: ₹${total.toFixed(0)}`;
            
            // Add event listeners for quantity buttons
            document.querySelectorAll('.increase-quantity').forEach(button => {
                button.addEventListener('click', function() {
                    const id = Number(this.dataset.id);
                    if (!Number.isFinite(id)) {
                        return;
                    }
                    const item = cart.find(item => Number(item.id) === id);
                    if (!item) {
                        return;
                    }
                    CartManager.updateQuantity(id, item.quantity + 1);
                    displayCart();
                });
            });
            
            document.querySelectorAll('.decrease-quantity').forEach(button => {
                button.addEventListener('click', function() {
                    const id = Number(this.dataset.id);
                    if (!Number.isFinite(id)) {
                        return;
                    }
                    const item = cart.find(item => Number(item.id) === id);
                    if (!item) {
                        return;
                    }
                    if (item.quantity > 1) {
                        CartManager.updateQuantity(id, item.quantity - 1);
                    } else {
                        CartManager.removeItem(id);
                    }
                    displayCart();
                });
            });
            
            document.querySelectorAll('.cart-item-remove').forEach(button => {
                button.addEventListener('click', function() {
                    const id = Number(this.dataset.id);
                    if (!Number.isFinite(id)) {
                        return;
                    }
                    CartManager.removeItem(id);
                    displayCart();
                });
            });
        }
    </script>
</body>
</html>
