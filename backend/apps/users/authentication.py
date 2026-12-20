from rest_framework.exceptions import AuthenticationFailed
from rest_framework_simplejwt.authentication import JWTAuthentication


class ActiveAccountJWTAuthentication(JWTAuthentication):
    """
    Reject JWT authentication for accounts that are
    disabled in Django or inactive in our application.
    """

    def get_user(self, validated_token):
        user = super().get_user(validated_token)

        if (
            not user.is_active
            or user.status != "active"
        ):
            raise AuthenticationFailed(
                "This account is inactive or disabled.",
                code="account_inactive",
            )

        return user