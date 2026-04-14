<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*" %>
<%@ page import="java.util.*" %>
<%@ page import="java.text.DecimalFormat" %>
<%@ page import="com.mycompany.caffeinecrazeweb.DBConnection" %>
<%
    // Check if user is admin
    Boolean isAdmin = (Boolean) session.getAttribute("isAdmin");
    if (isAdmin == null || !isAdmin) {
        response.sendRedirect(request.getContextPath() + "/admin/login.jsp");
        return;
    }
    
    String contextPath = request.getContextPath();
    DecimalFormat df = new DecimalFormat("#,##0.00");
    
    // Get filter parameters
    String category = request.getParameter("category");
    if (category == null) category = "";
    
    String search = request.getParameter("search");
    if (search == null) search = "";
    
    String availability = request.getParameter("availability");
    if (availability == null) availability = "";
    
    // Pagination
    int pageNum = 1;
    String pageParam = request.getParameter("page");
    if (pageParam != null && !pageParam.isEmpty()) {
        try {
            pageNum = Integer.parseInt(pageParam);
        } catch (NumberFormatException e) {
            pageNum = 1;
        }
    }
    int perPage = 10;
    int offset = (pageNum - 1) * perPage;
    
    // Variables for display
    String error = null;
    String success = null;
    int totalProducts = 0;
    int totalPages = 0;
    List<Map<String, Object>> products = new ArrayList<>();
    List<String> categories = new ArrayList<>();
    
    Connection conn = null;
    PreparedStatement pstmt = null;
    ResultSet rs = null;
    
    try {
        conn = DBConnection.getConnection();
        
        // Handle POST operations first
        if ("POST".equalsIgnoreCase(request.getMethod())) {
            String saveProduct = request.getParameter("save_product");
            String deleteProduct = request.getParameter("delete_product");
            
            // Add or update product
            if (saveProduct != null) {
                int productId = 0;
                String productIdParam = request.getParameter("product_id");
                if (productIdParam != null && !productIdParam.isEmpty()) {
                    try {
                        productId = Integer.parseInt(productIdParam);
                    } catch (NumberFormatException e) {
                        productId = 0;
                    }
                }
                
                String name = request.getParameter("name");
                String description = request.getParameter("description");
                double price = 0.0;
                try {
                    price = Double.parseDouble(request.getParameter("price"));
                } catch (NumberFormatException e) {
                    price = 0.0;
                }
                String categoryInput = request.getParameter("category");
                int isAvailable = request.getParameter("is_available") != null ? 1 : 0;
                String imageUrl = request.getParameter("image_url");
                
                try {
                    if (productId > 0) {
                        // Update existing product
                        pstmt = conn.prepareStatement(
                            "UPDATE products SET name = ?, description = ?, price = ?, category = ?, is_available = ?, image_url = ?, updated_at = CURRENT_TIMESTAMP WHERE product_id = ?"
                        );
                        pstmt.setString(1, name);
                        pstmt.setString(2, description);
                        pstmt.setDouble(3, price);
                        pstmt.setString(4, categoryInput);
                        pstmt.setInt(5, isAvailable);
                        pstmt.setString(6, imageUrl);
                        pstmt.setInt(7, productId);
                        pstmt.executeUpdate();
                    } else {
                        // Add new product
                        pstmt = conn.prepareStatement(
                            "INSERT INTO products (name, description, price, category, is_available, image_url) VALUES (?, ?, ?, ?, ?, ?)"
                        );
                        pstmt.setString(1, name);
                        pstmt.setString(2, description);
                        pstmt.setDouble(3, price);
                        pstmt.setString(4, categoryInput);
                        pstmt.setInt(5, isAvailable);
                        pstmt.setString(6, imageUrl);
                        pstmt.executeUpdate();
                    }
                    pstmt.close();
                    
                    // Redirect to refresh the page
                    response.sendRedirect("products.jsp?category=" + java.net.URLEncoder.encode(category, "UTF-8") + 
                        "&search=" + java.net.URLEncoder.encode(search, "UTF-8") + 
                        "&availability=" + java.net.URLEncoder.encode(availability, "UTF-8") + 
                        "&page=" + pageNum + "&success=1");
                    return;
                    
                } catch (SQLException e) {
                    error = "An error occurred while saving the product.";
                }
            }
            
            // Delete product
            if (deleteProduct != null) {
                int productId = 0;
                String productIdParam = request.getParameter("product_id");
                if (productIdParam != null && !productIdParam.isEmpty()) {
                    try {
                        productId = Integer.parseInt(productIdParam);
                    } catch (NumberFormatException e) {
                        productId = 0;
                    }
                }
                
                try {
                    pstmt = conn.prepareStatement("DELETE FROM products WHERE product_id = ?");
                    pstmt.setInt(1, productId);
                    pstmt.executeUpdate();
                    pstmt.close();
                    
                    // Redirect to refresh the page
                    response.sendRedirect("products.jsp?category=" + java.net.URLEncoder.encode(category, "UTF-8") + 
                        "&search=" + java.net.URLEncoder.encode(search, "UTF-8") + 
                        "&availability=" + java.net.URLEncoder.encode(availability, "UTF-8") + 
                        "&page=" + pageNum + "&success=2");
                    return;
                    
                } catch (SQLException e) {
                    error = "An error occurred while deleting the product.";
                }
            }
        }
        
        // Success message from redirect
        String successParam = request.getParameter("success");
        if (successParam != null) {
            if ("1".equals(successParam)) {
                success = "Product saved successfully.";
            } else if ("2".equals(successParam)) {
                success = "Product deleted successfully.";
            }
        }
        
        // Build dynamic query
        StringBuilder queryBuilder = new StringBuilder("SELECT * FROM products WHERE 1=1");
        StringBuilder countQueryBuilder = new StringBuilder("SELECT COUNT(*) as total FROM products WHERE 1=1");
        List<Object> params = new ArrayList<>();
        
        if (!category.isEmpty()) {
            queryBuilder.append(" AND category = ?");
            countQueryBuilder.append(" AND category = ?");
            params.add(category);
        }
        
        if (!search.isEmpty()) {
            queryBuilder.append(" AND (name LIKE ? OR description LIKE ?)");
            countQueryBuilder.append(" AND (name LIKE ? OR description LIKE ?)");
            params.add("%" + search + "%");
            params.add("%" + search + "%");
        }
        
        if (!availability.isEmpty()) {
            int isAvailableFilter = "1".equals(availability) ? 1 : 0;
            queryBuilder.append(" AND is_available = ?");
            countQueryBuilder.append(" AND is_available = ?");
            params.add(isAvailableFilter);
        }
        
        // Get total count
        pstmt = conn.prepareStatement(countQueryBuilder.toString());
        int paramIndex = 1;
        for (Object param : params) {
            if (param instanceof String) {
                pstmt.setString(paramIndex++, (String) param);
            } else if (param instanceof Integer) {
                pstmt.setInt(paramIndex++, (Integer) param);
            }
        }
        rs = pstmt.executeQuery();
        if (rs.next()) {
            totalProducts = rs.getInt("total");
        }
        rs.close();
        pstmt.close();
        
        totalPages = (int) Math.ceil((double) totalProducts / perPage);
        
        // Get products for current page
        queryBuilder.append(" ORDER BY name ASC LIMIT ?, ?");
        pstmt = conn.prepareStatement(queryBuilder.toString());
        paramIndex = 1;
        for (Object param : params) {
            if (param instanceof String) {
                pstmt.setString(paramIndex++, (String) param);
            } else if (param instanceof Integer) {
                pstmt.setInt(paramIndex++, (Integer) param);
            }
        }
        pstmt.setInt(paramIndex++, offset);
        pstmt.setInt(paramIndex, perPage);
        
        rs = pstmt.executeQuery();
        while (rs.next()) {
            Map<String, Object> product = new HashMap<>();
            product.put("product_id", rs.getInt("product_id"));
            product.put("name", rs.getString("name"));
            product.put("description", rs.getString("description"));
            product.put("price", rs.getDouble("price"));
            product.put("category", rs.getString("category"));
            product.put("is_available", rs.getInt("is_available"));
            product.put("image_url", rs.getString("image_url"));
            products.add(product);
        }
        rs.close();
        pstmt.close();
        
        // Get all categories for filter dropdown
        pstmt = conn.prepareStatement("SELECT DISTINCT category FROM products ORDER BY category");
        rs = pstmt.executeQuery();
        while (rs.next()) {
            String cat = rs.getString("category");
            if (cat != null) {
                categories.add(cat);
            }
        }
        rs.close();
        pstmt.close();
        
    } catch (SQLException e) {
        error = "An error occurred while loading products.";
    } finally {
        if (rs != null) try { rs.close(); } catch (SQLException e) {}
        if (pstmt != null) try { pstmt.close(); } catch (SQLException e) {}
        if (conn != null) DBConnection.closeConnection(conn);
    }
    
    // Helper function for escaping HTML
    class HtmlUtils {
        public static String escape(String input) {
            if (input == null) return "";
            return input.replace("&", "&amp;")
                       .replace("<", "&lt;")
                       .replace(">", "&gt;")
                       .replace("\"", "&quot;")
                       .replace("'", "&#39;");
        }
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Manage Products - Caffeine Craze Admin</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.1/font/bootstrap-icons.css" rel="stylesheet">
    <link href="<%=contextPath%>/css/admin-style.css" rel="stylesheet">
</head>
<body>
    <jsp:include page="header.jsp" />
    
    <div class="container-fluid">
        <div class="row">
            <jsp:include page="sidebar.jsp" />
            
            <main class="col-md-9 ms-sm-auto col-lg-10 px-md-4 py-4">
                <div class="d-flex justify-content-between flex-wrap flex-md-nowrap align-items-center pt-3 pb-2 mb-3 border-bottom">
                    <h1 class="h2">Manage Products</h1>
                    <button type="button" class="btn btn-primary" data-bs-toggle="modal" data-bs-target="#addProductModal">
                        <i class="bi bi-plus-circle me-1"></i> Add New Product
                    </button>
                </div>
                
                <% if (error != null) { %>
                    <div class="alert alert-danger"><%= error %></div>
                <% } %>
                
                <% if (success != null) { %>
                    <div class="alert alert-success"><%= success %></div>
                <% } %>
                
                <!-- Filters -->
                <div class="card mb-4">
                    <div class="card-header">
                        <h5 class="card-title mb-0">Filter Products</h5>
                    </div>
                    <div class="card-body">
                        <form action="<%=contextPath%>/admin/products.jsp" method="get" class="row g-3">
                            <div class="col-md-4">
                                <label class="form-label">Category</label>
                                <select name="category" class="form-select">
                                    <option value="">All Categories</option>
                                    <% for (String cat : categories) { %>
                                        <option value="<%= HtmlUtils.escape(cat) %>" <%= category.equals(cat) ? "selected" : "" %>>
                                            <%= HtmlUtils.escape(cat) %>
                                        </option>
                                    <% } %>
                                </select>
                            </div>
                            <div class="col-md-4">
                                <label class="form-label">Availability</label>
                                <select name="availability" class="form-select">
                                    <option value="">All</option>
                                    <option value="1" <%= "1".equals(availability) ? "selected" : "" %>>Available</option>
                                    <option value="0" <%= "0".equals(availability) ? "selected" : "" %>>Not Available</option>
                                </select>
                            </div>
                            <div class="col-md-4">
                                <label class="form-label">Search</label>
                                <div class="input-group">
                                    <input type="text" name="search" class="form-control" placeholder="Product name or description" value="<%= HtmlUtils.escape(search) %>">
                                    <button class="btn btn-primary" type="submit">
                                        <i class="bi bi-search"></i>
                                    </button>
                                </div>
                            </div>
                        </form>
                    </div>
                </div>
                
                <!-- Products Table -->
                <div class="card">
                    <div class="card-header">
                        <div class="d-flex justify-content-between align-items-center">
                            <h5 class="card-title mb-0">Products List</h5>
                            <span>Total: <%= totalProducts %> products</span>
                        </div>
                    </div>
                    <div class="card-body">
                        <div class="table-responsive">
                            <table class="table table-striped table-hover">
                                <thead>
                                    <tr>
                                        <th>ID</th>
                                        <th>Image</th>
                                        <th>Name</th>
                                        <th>Category</th>
                                        <th>Price</th>
                                        <th>Status</th>
                                        <th>Actions</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    <% if (products.isEmpty()) { %>
                                        <tr>
                                            <td colspan="7" class="text-center">No products found</td>
                                        </tr>
                                    <% } else { 
                                        for (Map<String, Object> product : products) { 
                                            int prodId = (Integer) product.get("product_id");
                                            String prodName = (String) product.get("name");
                                            String prodDesc = (String) product.get("description");
                                            double prodPrice = (Double) product.get("price");
                                            String prodCategory = (String) product.get("category");
                                            int prodAvailable = (Integer) product.get("is_available");
                                            String prodImage = (String) product.get("image_url");
                                    %>
                                            <tr>
                                                <td><%= prodId %></td>
                                                <td>
                                                    <% if (prodImage != null && !prodImage.isEmpty()) { %>
                                                        <img src="<%=contextPath%>/images/<%= HtmlUtils.escape(prodImage) %>" alt="<%= HtmlUtils.escape(prodName) %>" width="50" height="50" class="img-thumbnail">
                                                    <% } else { %>
                                                        <span class="text-muted">No image</span>
                                                    <% } %>
                                                </td>
                                                <td><%= HtmlUtils.escape(prodName) %></td>
                                                <td><%= HtmlUtils.escape(prodCategory) %></td>
                                                <td>&#8377;<%= df.format(prodPrice) %></td>
                                                <td>
                                                    <% if (prodAvailable == 1) { %>
                                                        <span class="badge bg-success">Available</span>
                                                    <% } else { %>
                                                        <span class="badge bg-danger">Not Available</span>
                                                    <% } %>
                                                </td>
                                                <td>
                                                    <button type="button" class="btn btn-sm btn-info view-product" data-bs-toggle="modal" data-bs-target="#viewProductModal" data-product-id="<%= prodId %>">
                                                        <i class="bi bi-eye"></i>
                                                    </button>
                                                    <button type="button" class="btn btn-sm btn-warning edit-product" data-bs-toggle="modal" data-bs-target="#addProductModal" 
                                                        data-product-id="<%= prodId %>"
                                                        data-name="<%= HtmlUtils.escape(prodName) %>"
                                                        data-description="<%= HtmlUtils.escape(prodDesc) %>"
                                                        data-price="<%= prodPrice %>"
                                                        data-category="<%= HtmlUtils.escape(prodCategory) %>"
                                                        data-available="<%= prodAvailable %>"
                                                        data-image="<%= HtmlUtils.escape(prodImage) %>">
                                                        <i class="bi bi-pencil"></i>
                                                    </button>
                                                    <button type="button" class="btn btn-sm btn-danger delete-product" data-bs-toggle="modal" data-bs-target="#deleteProductModal" data-product-id="<%= prodId %>" data-name="<%= HtmlUtils.escape(prodName) %>">
                                                        <i class="bi bi-trash"></i>
                                                    </button>
                                                </td>
                                            </tr>
                                    <% } } %>
                                </tbody>
                            </table>
                        </div>
                        
                        <!-- Pagination -->
                        <% if (totalPages > 1) { %>
                            <nav aria-label="Page navigation" class="mt-4">
                                <ul class="pagination justify-content-center">
                                    <li class="page-item <%= pageNum <= 1 ? "disabled" : "" %>">
                                        <a class="page-link" href="<%=contextPath%>/admin/products.jsp?category=<%= java.net.URLEncoder.encode(category, "UTF-8") %>&search=<%= java.net.URLEncoder.encode(search, "UTF-8") %>&availability=<%= java.net.URLEncoder.encode(availability, "UTF-8") %>&page=<%= pageNum - 1 %>">Previous</a>
                                    </li>
                                    
                                    <% for (int i = 1; i <= totalPages; i++) { %>
                                        <li class="page-item <%= i == pageNum ? "active" : "" %>">
                                            <a class="page-link" href="<%=contextPath%>/admin/products.jsp?category=<%= java.net.URLEncoder.encode(category, "UTF-8") %>&search=<%= java.net.URLEncoder.encode(search, "UTF-8") %>&availability=<%= java.net.URLEncoder.encode(availability, "UTF-8") %>&page=<%= i %>"><%= i %></a>
                                        </li>
                                    <% } %>
                                    
                                    <li class="page-item <%= pageNum >= totalPages ? "disabled" : "" %>">
                                        <a class="page-link" href="<%=contextPath%>/admin/products.jsp?category=<%= java.net.URLEncoder.encode(category, "UTF-8") %>&search=<%= java.net.URLEncoder.encode(search, "UTF-8") %>&availability=<%= java.net.URLEncoder.encode(availability, "UTF-8") %>&page=<%= pageNum + 1 %>">Next</a>
                                    </li>
                                </ul>
                            </nav>
                        <% } %>
                    </div>
                </div>
            </main>
        </div>
    </div>
    
    <!-- Add/Edit Product Modal -->
    <div class="modal fade" id="addProductModal" tabindex="-1" aria-labelledby="addProductModalLabel" aria-hidden="true">
        <div class="modal-dialog modal-lg">
            <div class="modal-content">
                <div class="modal-header">
                    <h5 class="modal-title" id="addProductModalLabel">Add New Product</h5>
                    <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
                </div>
                <form method="post" action="<%=contextPath%>/admin/products.jsp">
                    <div class="modal-body">
                        <input type="hidden" name="product_id" id="edit-product-id" value="0">
                        <input type="hidden" name="save_product" value="1">
                        
                        <div class="row mb-3">
                            <div class="col-md-6">
                                <label class="form-label">Product Name</label>
                                <input type="text" name="name" id="edit-name" class="form-control" required>
                            </div>
                            <div class="col-md-6">
                                <label class="form-label">Category</label>
                                <input type="text" name="category" id="edit-category" class="form-control" required>
                            </div>
                        </div>
                        
                        <div class="mb-3">
                            <label class="form-label">Description</label>
                            <textarea name="description" id="edit-description" class="form-control" rows="3"></textarea>
                        </div>
                        
                        <div class="row mb-3">
                            <div class="col-md-6">
                                <label class="form-label">Price (&#8377;)</label>
                                <input type="number" name="price" id="edit-price" class="form-control" step="0.01" min="0" required>
                            </div>
                            <div class="col-md-6">
                                <label class="form-label">Image URL</label>
                                <input type="text" name="image_url" id="edit-image" class="form-control" placeholder="e.g., product.jpg">
                                <small class="text-muted">Enter the filename of the image in the images folder</small>
                            </div>
                        </div>
                        
                        <div class="mb-3 form-check">
                            <input type="checkbox" name="is_available" id="edit-available" class="form-check-input" value="1">
                            <label class="form-check-label" for="edit-available">Product is available</label>
                        </div>
                    </div>
                    <div class="modal-footer">
                        <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Cancel</button>
                        <button type="submit" class="btn btn-primary">Save Product</button>
                    </div>
                </form>
            </div>
        </div>
    </div>
    
    <!-- View Product Modal -->
    <div class="modal fade" id="viewProductModal" tabindex="-1" aria-labelledby="viewProductModalLabel" aria-hidden="true">
        <div class="modal-dialog">
            <div class="modal-content">
                <div class="modal-header">
                    <h5 class="modal-title" id="viewProductModalLabel">Product Details</h5>
                    <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
                </div>
                <div class="modal-body">
                    <div id="productDetails">Loading...</div>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Close</button>
                </div>
            </div>
        </div>
    </div>
    
    <!-- Delete Product Modal -->
    <div class="modal fade" id="deleteProductModal" tabindex="-1" aria-labelledby="deleteProductModalLabel" aria-hidden="true">
        <div class="modal-dialog">
            <div class="modal-content">
                <div class="modal-header">
                    <h5 class="modal-title" id="deleteProductModalLabel">Confirm Delete</h5>
                    <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
                </div>
                <div class="modal-body">
                    <p>Are you sure you want to delete this product? This action cannot be undone.</p>
                    <p id="delete-product-name" class="fw-bold"></p>
                </div>
                <div class="modal-footer">
                    <form method="post" action="<%=contextPath%>/admin/products.jsp">
                        <input type="hidden" name="product_id" id="delete-product-id">
                        <input type="hidden" name="delete_product" value="1">
                        <button type="button" class="btn btn-secondary" data-bs-dismiss="modal">Cancel</button>
                        <button type="submit" class="btn btn-danger">Delete</button>
                    </form>
                </div>
            </div>
        </div>
    </div>
    
    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
    <script>
        document.addEventListener('DOMContentLoaded', function() {
            // View Product Details
            const viewButtons = document.querySelectorAll('.view-product');
            viewButtons.forEach(button => {
                button.addEventListener('click', function() {
                    const productId = this.getAttribute('data-product-id');
                    const productDetails = document.getElementById('productDetails');
                    productDetails.innerHTML = 'Loading...';
                    
                    // Fetch product details via AJAX
                    fetch('<%=contextPath%>/admin/get_product_details.jsp?product_id=' + productId)
                        .then(response => response.text())
                        .then(data => {
                            productDetails.innerHTML = data;
                        })
                        .catch(error => {
                            productDetails.innerHTML = 'Error loading product details.';
                            console.error('Error:', error);
                        });
                });
            });
            
            // Edit Product
            const editButtons = document.querySelectorAll('.edit-product');
            editButtons.forEach(button => {
                button.addEventListener('click', function() {
                    const productId = this.getAttribute('data-product-id');
                    const name = this.getAttribute('data-name');
                    const description = this.getAttribute('data-description');
                    const price = this.getAttribute('data-price');
                    const category = this.getAttribute('data-category');
                    const available = this.getAttribute('data-available') === '1';
                    const image = this.getAttribute('data-image');
                    
                    document.getElementById('edit-product-id').value = productId;
                    document.getElementById('edit-name').value = name;
                    document.getElementById('edit-description').value = description;
                    document.getElementById('edit-price').value = price;
                    document.getElementById('edit-category').value = category;
                    document.getElementById('edit-available').checked = available;
                    document.getElementById('edit-image').value = image;
                    
                    document.getElementById('addProductModalLabel').textContent = 'Edit Product';
                });
            });
            
            // Reset form when adding a new product
            const addProductButton = document.querySelector('[data-bs-target="#addProductModal"]');
            if (addProductButton) {
                addProductButton.addEventListener('click', function() {
                    document.getElementById('edit-product-id').value = '0';
                    document.getElementById('edit-name').value = '';
                    document.getElementById('edit-description').value = '';
                    document.getElementById('edit-price').value = '';
                    document.getElementById('edit-category').value = '';
                    document.getElementById('edit-available').checked = true;
                    document.getElementById('edit-image').value = '';
                    
                    document.getElementById('addProductModalLabel').textContent = 'Add New Product';
                });
            }
            
            // Delete Product
            const deleteButtons = document.querySelectorAll('.delete-product');
            deleteButtons.forEach(button => {
                button.addEventListener('click', function() {
                    const productId = this.getAttribute('data-product-id');
                    const productName = this.getAttribute('data-name');
                    
                    document.getElementById('delete-product-id').value = productId;
                    document.getElementById('delete-product-name').textContent = productName;
                });
            });
        });
    </script>
</body>
</html>