<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ page import="java.sql.*" %>
<%
    String contextPath = request.getContextPath();
    
    // Check if user is logged in
    Integer userId = (Integer) session.getAttribute("userId");
    if (userId == null) {
        response.sendRedirect(contextPath + "/auth/login.jsp");
        return;
    }
    
    // Check if form was submitted
    if (!"POST".equalsIgnoreCase(request.getMethod())) {
        response.sendRedirect(contextPath + "/cart.jsp");
        return;
    }
    
    // Get form data
    String fullName = request.getParameter("fullName");
    String phoneNumber = request.getParameter("phoneNumber");
    String streetAddress = request.getParameter("streetAddress");
    String city = request.getParameter("city");
    String area = request.getParameter("area");
    String pinCode = request.getParameter("pinCode");
    String landmark = request.getParameter("landmark");
    String instructions = request.getParameter("instructions");
    String addressType = request.getParameter("address_type");
    String cartData = request.getParameter("cart_data");
    String cartTotalStr = request.getParameter("cart_total");
    
    // Default values
    if (addressType == null || addressType.isEmpty()) addressType = "home";
    if (landmark == null) landmark = "";
    if (instructions == null) instructions = "";
    
    double cartTotal = 0;
    try {
        cartTotal = Double.parseDouble(cartTotalStr);
    } catch (Exception e) {
        cartTotal = 0;
    }
    
    // Validate input
    StringBuilder errors = new StringBuilder();
    
    if (fullName == null || fullName.trim().isEmpty()) {
        errors.append("Full name is required. ");
    }
    
    if (phoneNumber == null || !phoneNumber.matches("^[0-9]{10}$")) {
        errors.append("Valid 10-digit phone number is required. ");
    }
    
    if (streetAddress == null || streetAddress.trim().isEmpty()) {
        errors.append("Street address is required. ");
    }
    
    if (city == null || city.trim().isEmpty()) {
        errors.append("City is required. ");
    }
    
    if (area == null || area.trim().isEmpty()) {
        errors.append("Area/Locality is required. ");
    }
    
    if (pinCode == null || !pinCode.matches("^[0-9]{6}$")) {
        errors.append("Valid 6-digit PIN code is required. ");
    }
    
    if (cartData == null || cartData.trim().isEmpty()) {
        errors.append("Cart is empty. ");
    }
    
    // If there are errors, redirect back to cart page
    if (errors.length() > 0) {
        session.setAttribute("orderErrors", errors.toString());
        response.sendRedirect(contextPath + "/cart.jsp");
        return;
    }
    
    // Parse cart data (JSON format)
    // Expected format: [{"id":1,"name":"Product","price":100,"quantity":2,"image":"img.jpg"}, ...]
    java.util.List<java.util.Map<String, Object>> cartItems = new java.util.ArrayList<>();
    
    try {
        // Simple JSON parsing for cart items
        cartData = cartData.trim();
        if (cartData.startsWith("[") && cartData.endsWith("]")) {
            cartData = cartData.substring(1, cartData.length() - 1);
            
            // Split by },{ pattern
            String[] items = cartData.split("\\},\\s*\\{");
            for (String item : items) {
                item = item.replace("{", "").replace("}", "");
                java.util.Map<String, Object> itemMap = new java.util.HashMap<>();
                
                // Parse each key-value pair
                String[] pairs = item.split(",(?=(?:[^\"]*\"[^\"]*\")*[^\"]*$)");
                for (String pair : pairs) {
                    String[] keyValue = pair.split(":", 2);
                    if (keyValue.length == 2) {
                        String key = keyValue[0].trim().replace("\"", "");
                        String value = keyValue[1].trim().replace("\"", "");
                        
                        if (key.equals("id") || key.equals("quantity")) {
                            itemMap.put(key, Integer.parseInt(value));
                        } else if (key.equals("price")) {
                            itemMap.put(key, Double.parseDouble(value));
                        } else {
                            itemMap.put(key, value);
                        }
                    }
                }
                cartItems.add(itemMap);
            }
        }
    } catch (Exception e) {
        e.printStackTrace();
        session.setAttribute("orderErrors", "Invalid cart data format.");
        response.sendRedirect(contextPath + "/cart.jsp");
        return;
    }
    
    // Process the order
    Connection conn = null;
    PreparedStatement stmt = null;
    ResultSet rs = null;
    
    try {
        Class.forName("com.mysql.cj.jdbc.Driver");
        conn = DriverManager.getConnection(
            "jdbc:mysql://localhost:3306/caffeine_craze?useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=UTC",
            "root", ""
        );
        
        // Begin transaction
        conn.setAutoCommit(false);
        
        try {
            // Insert order
            stmt = conn.prepareStatement(
                "INSERT INTO orders (user_id, total_amount, status, payment_method) VALUES (?, ?, 'pending', 'cash on delivery')",
                Statement.RETURN_GENERATED_KEYS
            );
            stmt.setInt(1, userId);
            stmt.setDouble(2, cartTotal);
            stmt.executeUpdate();
            
            // Get order ID
            rs = stmt.getGeneratedKeys();
            int orderId = 0;
            if (rs.next()) {
                orderId = rs.getInt(1);
            }
            rs.close();
            stmt.close();
            
            // Insert order items
            stmt = conn.prepareStatement(
                "INSERT INTO order_items (order_id, product_id, quantity, price) VALUES (?, ?, ?, ?)"
            );
            
            for (java.util.Map<String, Object> item : cartItems) {
                stmt.setInt(1, orderId);
                stmt.setInt(2, (Integer) item.get("id"));
                stmt.setInt(3, (Integer) item.get("quantity"));
                stmt.setDouble(4, (Double) item.get("price"));
                stmt.executeUpdate();
            }
            stmt.close();
            
            // Insert delivery details
            stmt = conn.prepareStatement(
                "INSERT INTO order_delivery (order_id, full_name, phone_number, street_address, city, area, pin_code, landmark, instructions, address_type) " +
                "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"
            );
            stmt.setInt(1, orderId);
            stmt.setString(2, fullName.trim());
            stmt.setString(3, phoneNumber);
            stmt.setString(4, streetAddress.trim());
            stmt.setString(5, city.trim());
            stmt.setString(6, area.trim());
            stmt.setString(7, pinCode);
            stmt.setString(8, landmark);
            stmt.setString(9, instructions);
            stmt.setString(10, addressType);
            stmt.executeUpdate();
            stmt.close();
            
            // Commit transaction
            conn.commit();
            
            // Set success session attributes
            session.setAttribute("orderSuccess", true);
            session.setAttribute("orderId", orderId);
            
            // Redirect to order confirmation page
            response.sendRedirect(contextPath + "/order_confirmation.jsp");
            
        } catch (SQLException e) {
            // Rollback on error
            conn.rollback();
            throw e;
        }
        
    } catch (Exception e) {
        e.printStackTrace();
        session.setAttribute("orderErrors", "An error occurred while processing your order. Please try again.");
        response.sendRedirect(contextPath + "/cart.jsp");
    } finally {
        if (rs != null) try { rs.close(); } catch (SQLException e) {}
        if (stmt != null) try { stmt.close(); } catch (SQLException e) {}
        if (conn != null) try { conn.setAutoCommit(true); conn.close(); } catch (SQLException e) {}
    }
%>
