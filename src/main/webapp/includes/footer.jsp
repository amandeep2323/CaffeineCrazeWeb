<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ page import="java.util.Calendar" %>
<%
    String contextPath = request.getContextPath();
    int currentYear = Calendar.getInstance().get(Calendar.YEAR);
%>
    <footer class="bg-dark text-white py-4">
        <div class="container text-center">
            <p>Contact Us</p>
            <p>Email: <a href="mailto:contact@caffeinecraze.com" class="text-white">contact@caffeinecraze.com</a></p>
            <p>Phone: +1 234 567 890</p>
            <p>Address: 123 Coffee Street, City, Country</p>
            <p>&copy; <%= currentYear %> Caffeine Craze. All rights reserved.</p>
        </div>
    </footer>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
    <script src="<%= contextPath %>/js/cart.js?v=20260413-2"></script>
    <script>
        document.addEventListener('DOMContentLoaded', function() {
            // Initialize cart count
            if (typeof CartManager !== 'undefined') {
                CartManager.updateCartCount();
            }
        });
    </script>
</body>
</html>
