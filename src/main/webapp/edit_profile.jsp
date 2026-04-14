<?php
require_once 'includes/config.php';

// Check if user is logged in
if (!is_logged_in()) {
    redirect('auth/login.php');
}

// Get user data
$user = my_get_current_user($pdo);

if (!$user) {
    // If user data not found, log out and redirect
    session_unset();
    session_destroy();
    redirect('auth/login.php');
}

// Get user address
try {
    $stmt = $pdo->prepare("SELECT * FROM user_addresses WHERE user_id = ? AND is_default = 1");
    $stmt->execute([$_SESSION['user_id']]);
    $address = $stmt->fetch();
} catch (PDOException $e) {
    error_log('Error fetching address: ' . $e->getMessage());
    $address = null;
}

// Get user preferences
try {
    $stmt = $pdo->prepare("SELECT * FROM user_preferences WHERE user_id = ?");
    $stmt->execute([$_SESSION['user_id']]);
    $preferences = $stmt->fetch();
} catch (PDOException $e) {
    error_log('Error fetching preferences: ' . $e->getMessage());
    $preferences = null;
}

$errors = [];
$success = [];

// Handle form submissions
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $formType = $_POST['form_type'] ?? '';
    
    // Personal information form
    if ($formType === 'personal') {
        $firstName = sanitize_input($_POST['firstName'] ?? '');
        $lastName = sanitize_input($_POST['lastName'] ?? '');
        $phoneNumber = sanitize_input($_POST['phoneNumber'] ?? '');
        
        // Validate input
        if (empty($firstName)) {
            $errors[] = "First name is required";
        }
        
        if (empty($lastName)) {
            $errors[] = "Last name is required";
        }
        
        if (!empty($phoneNumber) && !preg_match('/^[0-9]{10}$/', $phoneNumber)) {
            $errors[] = "Phone number must be 10 digits";
        }
        
        // Update user if no errors
        if (empty($errors)) {
            try {
                $displayName = $firstName . ' ' . $lastName;
                
                $stmt = $pdo->prepare("
                    UPDATE users 
                    SET first_name = ?, last_name = ?, display_name = ?, phone_number = ?, last_updated = CURRENT_TIMESTAMP
                    WHERE user_id = ?
                ");
                
                $stmt->execute([$firstName, $lastName, $displayName, $phoneNumber, $_SESSION['user_id']]);
                
                $success[] = "Personal information updated successfully";
                
                // Update session display name
                $_SESSION['display_name'] = $displayName;
                
                // Refresh user data
                $user = my_get_current_user($pdo);
                
            } catch (PDOException $e) {
                error_log('Error updating user: ' . $e->getMessage());
                $errors[] = "An error occurred while updating your information";
            }
        }
    }
    
    // Address form
    elseif ($formType === 'address') {
        $street = sanitize_input($_POST['street'] ?? '');
        $city = sanitize_input($_POST['city'] ?? '');
        $area = sanitize_input($_POST['area'] ?? '');
        $state = sanitize_input($_POST['state'] ?? '');
        $pinCode = sanitize_input($_POST['pinCode'] ?? '');
        $landmark = sanitize_input($_POST['landmark'] ?? '');
        
        // Validate input
        if (!empty($pinCode) && !preg_match('/^[0-9]{6}$/', $pinCode)) {
            $errors[] = "PIN code must be 6 digits";
        }
        
        // Update or insert address if no errors
        if (empty($errors)) {
            try {
                if ($address) {
                    // Update existing address
                    $stmt = $pdo->prepare("
                        UPDATE user_addresses 
                        SET street = ?, city = ?, area = ?, state = ?, pin_code = ?, landmark = ?
                        WHERE user_id = ? AND is_default = 1
                    ");
                    
                    $stmt->execute([$street, $city, $area, $state, $pinCode, $landmark, $_SESSION['user_id']]);
                } else {
                    // Insert new address
                    $stmt = $pdo->prepare("
                        INSERT INTO user_addresses (user_id, street, city, area, state, pin_code, landmark, is_default)
                        VALUES (?, ?, ?, ?, ?, ?, ?, 1)
                    ");
                    
                    $stmt->execute([$_SESSION['user_id'], $street, $city, $area, $state, $pinCode, $landmark]);
                }
                
                $success[] = "Address updated successfully";
                
                // Refresh address data
                $stmt = $pdo->prepare("SELECT * FROM user_addresses WHERE user_id = ? AND is_default = 1");
                $stmt->execute([$_SESSION['user_id']]);
                $address = $stmt->fetch();
                
            } catch (PDOException $e) {
                error_log('Error updating address: ' . $e->getMessage());
                $errors[] = "An error occurred while updating your address";
            }
        }
    }
    
    // Preferences form
    elseif ($formType === 'preferences') {
        $notifications = isset($_POST['notifications']) ? 1 : 0;
        $marketing = isset($_POST['marketing']) ? 1 : 0;
        $orderUpdates = isset($_POST['orderUpdates']) ? 1 : 0;
        
        try {
            if ($preferences) {
                // Update existing preferences
                $stmt = $pdo->prepare("
                    UPDATE user_preferences 
                    SET notifications = ?, marketing = ?, order_updates = ?
                    WHERE user_id = ?
                ");
                
                $stmt->execute([$notifications, $marketing, $orderUpdates, $_SESSION['user_id']]);
            } else {
                // Insert new preferences
                $stmt = $pdo->prepare("
                    INSERT INTO user_preferences (user_id, notifications, marketing, order_updates)
                    VALUES (?, ?, ?, ?)
                ");
                
                $stmt->execute([$_SESSION['user_id'], $notifications, $marketing, $orderUpdates]);
            }
            
            $success[] = "Preferences updated successfully";
            
            // Refresh preferences data
            $stmt = $pdo->prepare("SELECT * FROM user_preferences WHERE user_id = ?");
            $stmt->execute([$_SESSION['user_id']]);
            $preferences = $stmt->fetch();
            
        } catch (PDOException $e) {
            error_log('Error updating preferences: ' . $e->getMessage());
            $errors[] = "An error occurred while updating your preferences";
        }
    }
    
    // Password form
    elseif ($formType === 'password') {
        $currentPassword = $_POST['currentPassword'] ?? '';
        $newPassword = $_POST['newPassword'] ?? '';
        $confirmPassword = $_POST['confirmPassword'] ?? '';
        
        // Validate input
        if (empty($currentPassword)) {
            $errors[] = "Current password is required";
        }
        
        if (empty($newPassword)) {
            $errors[] = "New password is required";
        } elseif (strlen($newPassword) < 6) {
            $errors[] = "New password must be at least 6 characters long";
        }
        
        if ($newPassword !== $confirmPassword) {
            $errors[] = "New passwords do not match";
        }
        
        // Verify current password
        if (empty($errors)) {
            if (!password_verify($currentPassword, $user['password_hash'])) {
                $errors[] = "Current password is incorrect";
            }
        }
        
        // Update password if no errors
        if (empty($errors)) {
            try {
                $passwordHash = password_hash($newPassword, PASSWORD_DEFAULT);
                
                $stmt = $pdo->prepare("
                    UPDATE users 
                    SET password_hash = ?, last_updated = CURRENT_TIMESTAMP
                    WHERE user_id = ?
                ");
                
                $stmt->execute([$passwordHash, $_SESSION['user_id']]);
                
                $success[] = "Password updated successfully";
                
            } catch (PDOException $e) {
                error_log('Error updating password: ' . $e->getMessage());
                $errors[] = "An error occurred while updating your password";
            }
        }
    }
}
?>

<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Edit Profile - Caffeine Craze</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="css/login.css" rel="stylesheet">
    <link href="css/order-styles.css" rel="stylesheet">
    <style>
        .profile-section {
            background-color: rgb(254, 254, 254, 0.5);
            padding: 25px;
            border-radius: 10px;
            margin-bottom: 30px;
            box-shadow: 0 3px 15px rgba(0, 0, 0, 0.1);
        }
        
        .profile-header {
            display: flex;
            align-items: center;
            margin-bottom: 20px;
        }
        
        .profile-avatar {
            width: 80px;
            height: 80px;
            border-radius: 50%;
            background-color: #9c5a5a;
            color: white;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 36px;
            margin-right: 20px;
        }
        
        .profile-name {
            font-size: 24px;
            font-weight: bold;
            color: #333;
        }
        
        .profile-email {
            color: #666;
        }
        
        .profile-section h3 {
            color: #9c5a5a;
            margin-bottom: 15px;
            padding-bottom: 10px;
            border-bottom: 1px solid #eee;
        }
        
        .nav-tabs {
            border-bottom: 1px solid #9c5a5a;
            margin-bottom: 20px;
        }
        
        .nav-tabs .nav-link {
            color: #666;
            border: none;
            padding: 10px 20px;
            border-radius: 0;
        }
        
        .nav-tabs .nav-link.active {
            color: #9c5a5a;
            font-weight: bold;
            border-bottom: 3px solid #9c5a5a;
            background-color: transparent;
        }
        
        .form-section {
            margin-bottom: 30px;
        }
        
        .form-section-title {
            font-size: 18px;
            font-weight: bold;
            margin-bottom: 15px;
            color: #555;
        }
        
        .btn-save {
            background-color: #9c5a5a;
            color: white;
            border: none;
            padding: 10px 20px;
            border-radius: 5px;
            font-weight: bold;
        }
        
        .btn-save:hover {
            background-color: #8a4a4a;
        }
    </style>
</head>
<body>
    <?php include_once 'includes/header.php'; ?>

    <div class="container">
        <h1 class="heading fade-in">Edit Profile</h1>
        
        <div class="form-container fade-in">
            <?php if (!empty($errors)): ?>
                <div class="alert alert-danger">
                    <ul class="mb-0">
                        <?php foreach ($errors as $error): ?>
                            <li><?php echo $error; ?></li>
                        <?php endforeach; ?>
                    </ul>
                </div>
            <?php endif; ?>
            
            <?php if (!empty($success)): ?>
                <div class="alert alert-success">
                    <ul class="mb-0">
                        <?php foreach ($success as $message): ?>
                            <li><?php echo $message; ?></li>
                        <?php endforeach; ?>
                    </ul>
                </div>
            <?php endif; ?>
            
            <div class="profile-section">
                <div class="profile-header">
                    <div class="profile-avatar">
                        <?php
                        // Display user initials
                        $initials = '';
                        $nameParts = explode(' ', $user['display_name']);
                        foreach ($nameParts as $part) {
                            $initials .= strtoupper(substr($part, 0, 1));
                        }
                        echo htmlspecialchars($initials);
                        ?>
                    </div>
                    <div>
                        <div class="profile-name"><?php echo htmlspecialchars($user['display_name']); ?></div>
                        <div class="profile-email"><?php echo htmlspecialchars($user['email']); ?></div>
                        <div class="mt-2">Member since: <?php echo date('F j, Y', strtotime($user['created_at'])); ?></div>
                    </div>
                </div>
                
                <ul class="nav nav-tabs" id="profileTabs" role="tablist">
                    <li class="nav-item" role="presentation">
                        <button class="nav-link active" id="personal-tab" data-bs-toggle="tab" data-bs-target="#personal-info" type="button" role="tab">Personal Info</button>
                    </li>
                    <li class="nav-item" role="presentation">
                        <button class="nav-link" id="address-tab" data-bs-toggle="tab" data-bs-target="#address-info" type="button" role="tab">Address</button>
                    </li>
                    <li class="nav-item" role="presentation">
                        <button class="nav-link" id="security-tab" data-bs-toggle="tab" data-bs-target="#security-info" type="button" role="tab">Security</button>
                    </li>
                    <li class="nav-item" role="presentation">
                        <button class="nav-link" id="preferences-tab" data-bs-toggle="tab" data-bs-target="#preferences-info" type="button" role="tab">Preferences</button>
                    </li>
                </ul>
                
                <div class="tab-content" id="profileTabsContent">
                    <!-- Personal Information Tab -->
                    <div class="tab-pane fade show active" id="personal-info" role="tabpanel" aria-labelledby="personal-tab">
                        <form id="personal-form" method="post" action="profile_edit.php">
                            <input type="hidden" name="form_type" value="personal">
                            <div class="row g-3">
                                <div class="col-md-6">
                                    <label class="form-label">First Name</label>
                                    <input type="text" class="form-control" id="personal-firstName" name="firstName" value="<?php echo htmlspecialchars($user['first_name']); ?>" required>
                                </div>
                                <div class="col-md-6">
                                    <label class="form-label">Last Name</label>
                                    <input type="text" class="form-control" id="personal-lastName" name="lastName" value="<?php echo htmlspecialchars($user['last_name']); ?>" required>
                                </div>
                                <div class="col-md-6">
                                    <label class="form-label">Email</label>
                                    <input type="email" class="form-control" id="personal-email" value="<?php echo htmlspecialchars($user['email']); ?>" readonly>
                                    <small class="text-muted">To change email, please contact support</small>
                                </div>
                                <div class="col-md-6">
                                    <label class="form-label">Phone Number</label>
                                    <input type="tel" class="form-control" id="personal-phone" name="phoneNumber" pattern="[0-9]{10}" value="<?php echo htmlspecialchars($user['phone_number'] ?? ''); ?>">
                                    <small class="text-muted">10-digit number without spaces or dashes</small>
                                </div>
                                <div class="col-12 mt-4">
                                    <button type="submit" class="btn btn-save">Save Changes</button>
                                </div>
                            </div>
                        </form>
                    </div>
                    
                    <!-- Address Tab -->
                    <div class="tab-pane fade" id="address-info" role="tabpanel" aria-labelledby="address-tab">
                        <form id="address-form" method="post" action="profile_edit.php">
                            <input type="hidden" name="form_type" value="address">
                            <div class="row g-3">
                                <div class="col-12">
                                    <label class="form-label">Street Address</label>
                                    <input type="text" class="form-control" id="address-street" name="street" value="<?php echo htmlspecialchars($address['street'] ?? ''); ?>">
                                </div>
                                <div class="col-md-6">
                                    <label class="form-label">City</label>
                                    <input type="text" class="form-control" id="address-city" name="city" value="<?php echo htmlspecialchars($address['city'] ?? ''); ?>">
                                </div>
                                <div class="col-md-6">
                                    <label class="form-label">Area/Locality</label>
                                    <input type="text" class="form-control" id="address-area" name="area" value="<?php echo htmlspecialchars($address['area'] ?? ''); ?>">
                                </div>
                                <div class="col-md-4">
                                    <label class="form-label">State</label>
                                    <select class="form-select" id="address-state" name="state">
                                        <option value="">Select State</option>
                                        <?php
                                        $states = [
                                            'Andhra Pradesh', 'Arunachal Pradesh', 'Assam', 'Bihar', 'Chhattisgarh',
                                            'Goa', 'Gujarat', 'Haryana', 'Himachal Pradesh', 'Jharkhand',
                                            'Karnataka', 'Kerala', 'Madhya Pradesh', 'Maharashtra', 'Manipur',
                                            'Meghalaya', 'Mizoram', 'Nagaland', 'Odisha', 'Punjab',
                                            'Rajasthan', 'Sikkim', 'Tamil Nadu', 'Telangana', 'Tripura',
                                            'Uttar Pradesh', 'Uttarakhand', 'West Bengal', 'Andaman and Nicobar Islands',
                                            'Chandigarh', 'Dadra and Nagar Haveli and Daman and Diu',
                                            'Delhi', 'Jammu and Kashmir', 'Ladakh', 'Lakshadweep', 'Puducherry'
                                        ];
                                        
                                        $currentState = $address['state'] ?? '';
                                        
                                        foreach ($states as $state) {
                                            $selected = ($currentState === $state) ? 'selected' : '';
                                            echo "<option value=\"" . htmlspecialchars($state) . "\" $selected>" . htmlspecialchars($state) . "</option>";
                                        }
                                        ?>
                                    </select>
                                </div>
                                <div class="col-md-4">
                                    <label class="form-label">PIN Code</label>
                                    <input type="text" class="form-control" id="address-pinCode" name="pinCode" pattern="[0-9]{6}" value="<?php echo htmlspecialchars($address['pin_code'] ?? ''); ?>">
                                </div>
                                <div class="col-md-4">
                                    <label class="form-label">Country</label>
                                    <input type="text" class="form-control" id="address-country" name="country" value="India" readonly>
                                </div>
                                <div class="col-12">
                                    <label class="form-label">Landmark (Optional)</label>
                                    <input type="text" class="form-control" id="address-landmark" name="landmark" value="<?php echo htmlspecialchars($address['landmark'] ?? ''); ?>">
                                </div>
                                <div class="col-12 mt-4">
                                    <button type="submit" class="btn btn-save">Save Changes</button>
                                </div>
                            </div>
                        </form>
                    </div>
                    
                    <!-- Security Tab -->
                    <div class="tab-pane fade" id="security-info" role="tabpanel" aria-labelledby="security-tab">
                        <div class="form-section">
                            <div class="form-section-title">Change Password</div>
                            <form id="password-form" method="post" action="profile_edit.php">
                                <input type="hidden" name="form_type" value="password">
                                <div class="row g-3">
                                    <div class="col-md-4">
                                        <label class="form-label">Current Password</label>
                                        <input type="password" class="form-control" id="security-current-password" name="currentPassword" required>
                                    </div>
                                    <div class="col-md-4">
                                        <label class="form-label">New Password</label>
                                        <input type="password" class="form-control" id="security-new-password" name="newPassword" required minlength="6">
                                    </div>
                                    <div class="col-md-4">
                                        <label class="form-label">Confirm New Password</label>
                                        <input type="password" class="form-control" id="security-confirm-password" name="confirmPassword" required minlength="6">
                                    </div>
                                    <div class="col-12 mt-3">
                                        <button type="submit" class="btn btn-save">Update Password</button>
                                    </div>
                                </div>
                            </form>
                        </div>
                    </div>
                    
                    <!-- Preferences Tab -->
                    <div class="tab-pane fade" id="preferences-info" role="tabpanel" aria-labelledby="preferences-tab">
                        <form id="preferences-form" method="post" action="profile_edit.php">
                            <input type="hidden" name="form_type" value="preferences">
                            <div class="row g-3">
                                <div class="col-12">
                                    <div class="form-check form-switch">
                                        <input class="form-check-input" type="checkbox" id="pref-notifications" name="notifications" <?php echo ($preferences && $preferences['notifications']) ? 'checked' : ''; ?>>
                                        <label class="form-check-label" for="pref-notifications">Email Notifications</label>
                                        <div class="text-muted small">Receive notifications about your orders and account</div>
                                    </div>
                                </div>
                                <div class="col-12">
                                    <div class="form-check form-switch">
                                        <input class="form-check-input" type="checkbox" id="pref-marketing" name="marketing" <?php echo ($preferences && $preferences['marketing']) ? 'checked' : ''; ?>>
                                        <label class="form-check-label" for="pref-marketing">Marketing Emails</label>
                                        <div class="text-muted small">Receive promotional offers and updates</div>
                                    </div>
                                </div>
                                <div class="col-12">
                                    <div class="form-check form-switch">
                                        <input class="form-check-input" type="checkbox" id="pref-orderUpdates" name="orderUpdates" <?php echo ($preferences && $preferences['order_updates']) ? 'checked' : ''; ?>>
                                        <label class="form-check-label" for="pref-orderUpdates">Order Status Updates</label>
                                        <div class="text-muted small">Receive updates about your order status</div>
                                    </div>
                                </div>
                                <div class="col-12 mt-4">
                                    <button type="submit" class="btn btn-save">Save Preferences</button>
                                </div>
                            </div>
                        </form>
                    </div>
                </div>
                
                <div class="mt-4 text-center">
                    <a href="profile.php" class="btn btn-secondary">Back to Profile</a>
                </div>
            </div>
        </div>
    </div>

    <?php include_once 'includes/footer.php'; ?>
</body>
</html>
