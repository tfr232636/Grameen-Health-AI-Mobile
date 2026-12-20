from django.urls import path

from .views import ActiveAccountTokenRefreshView

from .views import (
    RegisterView,
    CustomLoginView,
    MeView,
    LogoutView,

    AdminTestView,
    DoctorTestView,
    CHWTestView,
    PatientTestView,

    AdminUserListView,
    AdminUserStatusView,
    AdminDoctorVerificationView,
    AdminDoctorCreateView,
)


urlpatterns = [

    # ========================================
    # AUTHENTICATION
    # ========================================

    path(
        "register/",
        RegisterView.as_view(),
        name="register",
    ),

    path(
        "login/",
        CustomLoginView.as_view(),
        name="login",
    ),

    path(
        "refresh/",
        ActiveAccountTokenRefreshView.as_view(),
        name="token_refresh",
    ),

    

    path(
        "me/",
        MeView.as_view(),
        name="me",
    ),

    path(
        "logout/",
        LogoutView.as_view(),
        name="logout",
    ),

    # ========================================
    # ADMIN USER MANAGEMENT
    # ========================================

    path(
        "admin/users/",
        AdminUserListView.as_view(),
        name="admin-user-list",
    ),

    path(
        "admin/users/<int:pk>/status/",
        AdminUserStatusView.as_view(),
        name="admin-user-status",
    ),
    # ========================================
    # ADMIN DOCTOR VERIFICATION
    # ========================================

    path(
        "admin/doctors/<int:pk>/verify/",
        AdminDoctorVerificationView.as_view(),
        name="admin-doctor-verify",
    ),
    # ========================================
    # ROLE TEST ENDPOINTS
    # ========================================

    path(
        "test/admin/",
        AdminTestView.as_view(),
    ),

    path(
        "test/doctor/",
        DoctorTestView.as_view(),
    ),

    path(
        "test/chw/",
        CHWTestView.as_view(),
    ),

    path(
        "test/patient/",
        PatientTestView.as_view(),
    ),
    # ========================================
    # ADMIN DOCTOR ACCOUNT CREATION
    # ========================================n
    path(
        "admin/doctors/create/",
        AdminDoctorCreateView.as_view(),
        name="admin-doctor-create",
    ),

]

# ============================================================
# PASSWORD RESET ENDPOINTS
# ============================================================

from .password_reset_views import ForgotPasswordView

urlpatterns += [
    path(
        "forgot-password/",
        ForgotPasswordView.as_view(),
        name="forgot-password",
    ),
]



# ============================================================
# OTP VERIFICATION ENDPOINT
# ============================================================

from .password_reset_views import VerifyResetOTPView

urlpatterns += [
    path(
        "verify-reset-otp/",
        VerifyResetOTPView.as_view(),
        name="verify-reset-otp",
    ),
]



# ============================================================
# RESET PASSWORD ENDPOINT
# ============================================================

from .password_reset_views import ResetPasswordView

urlpatterns += [
    path(
        "reset-password/",
        ResetPasswordView.as_view(),
        name="reset-password",
    ),
]



# ============================================================
# ADMIN DASHBOARD STATISTICS
# ============================================================

from .admin_dashboard_views import AdminDashboardStatsView

urlpatterns += [
    path(
        "admin/dashboard/stats/",
        AdminDashboardStatsView.as_view(),
        name="admin-dashboard-stats",
    ),
]


from .admin_doctor_views import AdminDoctorCredentialView

urlpatterns += [
    path(
        "admin/doctors/<int:user_id>/credentials/",
        AdminDoctorCredentialView.as_view(),
        name="admin-doctor-credentials",
    ),
]

