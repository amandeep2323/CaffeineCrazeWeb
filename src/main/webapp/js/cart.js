// Cart functionality for Caffeine Craze
const CART_STORAGE_KEY = "caffeinecraze_cart";

function toNumber(value) {
    if (typeof value === "number") {
        return Number.isFinite(value) ? value : NaN;
    }
    if (typeof value === "string") {
        const cleaned = value.replace(/[^0-9.-]/g, "").trim();
        if (!cleaned) {
            return NaN;
        }
        return Number(cleaned);
    }
    return Number(value);
}

function normalizeImageName(value) {
    if (!value) {
        return "default.jpg";
    }

    const normalized = String(value);
    const fromImages = normalized.split("/images/");
    const imageName = fromImages[fromImages.length - 1].replace(/^\/+/, "").trim();
    return imageName || "default.jpg";
}

function getCatalogProduct(id) {
    if (!window.CartProductCatalog || !Number.isFinite(id)) {
        return null;
    }

    const key = String(Math.trunc(id));
    const product = window.CartProductCatalog[key];
    return product && typeof product === "object" ? product : null;
}

function normalizeCartItem(item) {
    if (!item || typeof item !== "object") {
        return null;
    }

    const id = toNumber(item.id ?? item.productId ?? item.product_id ?? item.itemId);
    const catalogProduct = getCatalogProduct(id);
    const name = String(item.name ?? item.productName ?? item.product_name ?? item.title ?? catalogProduct?.name ?? "").trim() || "Unknown Item";
    const rawPrice = toNumber(item.price);
    const price = Number.isFinite(rawPrice) && rawPrice > 0
        ? rawPrice
        : toNumber(catalogProduct?.price);
    const quantity = Number(item.quantity) > 0 ? Number(item.quantity) : 1;

    if (!Number.isFinite(id) || id <= 0 || !Number.isFinite(price) || price <= 0) {
        return null;
    }

    return {
        id,
        name,
        price,
        quantity,
        image: normalizeImageName(item.image ?? item.imageUrl ?? item.image_url ?? catalogProduct?.image),
    };
}

// Cart management functions
const CartManager = {
    // Get cart from localStorage
    getCart: () => {
        const cartData = localStorage.getItem(CART_STORAGE_KEY);
        if (!cartData) {
            return [];
        }

        try {
            const parsedCart = JSON.parse(cartData);
            const normalizedCart = Array.isArray(parsedCart)
                ? parsedCart.map(normalizeCartItem).filter(Boolean)
                : [];

            // Keep localStorage aligned with the normalized schema.
            if (normalizedCart.length !== (Array.isArray(parsedCart) ? parsedCart.length : 0)) {
                localStorage.setItem(CART_STORAGE_KEY, JSON.stringify(normalizedCart));
            }

            return normalizedCart;
        } catch (error) {
            console.error("Invalid cart data in localStorage", error);
            localStorage.removeItem(CART_STORAGE_KEY);
            return [];
        }
    },

    // Save cart to localStorage
    saveCart: (cart) => {
        localStorage.setItem(CART_STORAGE_KEY, JSON.stringify(cart));
    },

    // Add item to cart
    addItem: function(item) {
        const cart = this.getCart();
        const normalizedItem = normalizeCartItem(item);

        if (!normalizedItem) {
            console.error("Invalid item provided to CartManager.addItem", item);
            return cart;
        }

        // Check if item already exists in cart
        const existingItemIndex = cart.findIndex((cartItem) => cartItem.id === normalizedItem.id);

        if (existingItemIndex !== -1) {
            // Increment quantity if item already exists
            cart[existingItemIndex].quantity += normalizedItem.quantity;
        } else {
            // Add new item with quantity
            cart.push(normalizedItem);
        }

        this.saveCart(cart);
        this.updateCartCount();

        return cart;
    },

    // Remove item from cart
    removeItem: function(itemId) {
        let cart = this.getCart();
        const normalizedId = Number(itemId);
        cart = cart.filter((item) => Number(item.id) !== normalizedId);
        this.saveCart(cart);
        this.updateCartCount();

        return cart;
    },

    // Update item quantity
    updateQuantity: function(itemId, quantity) {
        const cart = this.getCart();
        const normalizedId = Number(itemId);
        const itemIndex = cart.findIndex((item) => Number(item.id) === normalizedId);

        if (itemIndex !== -1) {
            if (quantity <= 0) {
                // Remove item if quantity is 0 or negative
                return this.removeItem(itemId);
            }

            cart[itemIndex].quantity = quantity;
            this.saveCart(cart);
            this.updateCartCount();
        }

        return cart;
    },

    // Clear the entire cart
    clearCart: function() {
        localStorage.removeItem(CART_STORAGE_KEY);
        this.updateCartCount();
    },

    // Calculate cart total
    getCartTotal: function() {
        const cart = this.getCart();
        return cart.reduce((total, item) => total + item.price * item.quantity, 0);
    },

    // Check if cart is empty
    isCartEmpty: function() {
        const cart = this.getCart();
        return cart.length === 0 || this.getCartTotal() <= 0;
    },

    // Get total number of items in cart
    getItemCount: function() {
        const cart = this.getCart();
        return cart.reduce((count, item) => count + item.quantity, 0);
    },

    // Update cart count display
    updateCartCount: function() {
        const cartCountElement = document.getElementById("cart-count");
        if (cartCountElement) {
            const count = this.getItemCount();
            cartCountElement.textContent = count;
            cartCountElement.style.display = count > 0 ? "flex" : "none";
        }
    },

    // Show notification when item is added to cart
    showNotification: (message) => {
        // Create notification element if it doesn't exist
        let notification = document.getElementById("cart-notification");

        if (!notification) {
            notification = document.createElement("div");
            notification.id = "cart-notification";
            document.body.appendChild(notification);
        }

        // Set message and show notification
        notification.textContent = message;
        notification.classList.add("show");

        // Hide notification after 3 seconds
        setTimeout(() => {
            notification.classList.remove("show");
        }, 3000);
    },
};

// Initialize cart count on page load
document.addEventListener("DOMContentLoaded", () => {
    CartManager.updateCartCount();
});
