from django.conf import settings


def deploy_settings(request):
    """Deployment settings for the templates (see mdcs_home.deploy_config)."""
    return {
        "NEXUSLIMS": settings.NEXUSLIMS_DEPLOY,
        "DOCUMENTATION_LINK": settings.DOCUMENTATION_LINK,
    }
