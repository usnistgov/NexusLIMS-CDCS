"""XSL Transformation tag
"""

from django import template
from django.conf import settings
from django.contrib.staticfiles import finders
from lxml import etree

from core_main_app.commons import exceptions
from core_main_app.components.template_xsl_rendering import (
    api as template_xsl_rendering_api,
)
from core_main_app.components.xsl_transformation import api as xsl_transformation_api
from core_main_app.settings import DEFAULT_DATA_RENDERING_XSLT
from core_main_app.utils.file import read_file_content
# from core_main_app.utils.xml import xsl_transform
from mdcs_home.utils.xml import xsl_transform

from traceback import format_exc

register = template.Library()


class XSLType(object):
    type_list = "List"
    type_detail = "Detail"


def _xslt_params():
    """XSLT parameters: file and preview base URLs ([files] of
    nexuslims-deploy.toml) and the URL of the static files."""
    files = settings.NEXUSLIMS_DEPLOY["files"]
    return {
        "datasetBaseUrl": etree.XSLT.strparam(files["dataset_base_url"]),
        "previewBaseUrl": etree.XSLT.strparam(files["preview_base_url"]),
        "staticUrl": etree.XSLT.strparam(settings.STATIC_URL),
    }


@register.simple_tag(name="xsl_transform_list")
def render_xml_as_html(*args, **kwargs):
    """Render an XML to HTML using the list xslt.
    Args:
        *args:
        **kwargs:
            ``xml_content``, ``template_id``, and ``template_hash`` will be 
            explicity parsed. Other kwargs will be passed to the XSLT object as
            parameters

    Returns:
        HTML

    """
    xml_content = kwargs.pop("xml_content")
    template_id = kwargs.pop("template_id", None)
    template_hash = kwargs.pop("template_hash", None)
    xsl_transform_id = kwargs.pop("xslt_id", None)
    detail_url = '"{}"'.format(kwargs.pop('detail_url', '#'))
    # print(f"xml_content: {xml_content}")
    # print(f"template_id: {template_id}")
    # print(f"template_hash: {template_hash}")
    # print(f"xsl_transform_id: {xsl_transform_id}")
    # print(f"detail_url: {detail_url}")

    return _render_xml_as_html(
        xml_content,
        template_id,
        template_hash,
        XSLType.type_list,
        xsl_transform_id,
        detail_url=detail_url,
        **_xslt_params(),
    )


@register.simple_tag(name="xsl_transform_detail")
def render_xml_as_html(*args, **kwargs):
    """Render an XML to HTML using the detail xslt.
    Args:
        *args:
        **kwargs:

    Returns:
        HTML

    """
    xml_content = kwargs.pop("xml_content")
    template_id = kwargs.pop("template_id", None)
    template_hash = kwargs.pop("template_hash", None)
    xsl_transform_id = kwargs.pop("xslt_id", None)

    return _render_xml_as_html(
        xml_content,
        template_id,
        template_hash,
        XSLType.type_detail,
        xsl_transform_id,
        **_xslt_params(),
    )


def _render_xml_as_html(
    xml_string,
    template_id=None,
    template_hash=None,
    xslt_type=XSLType.type_list,
    xsl_transform_id=None,
    **kwargs
):
    """Render an XML to HTML according to an xslt type (list or detail).
    Args:
        xml_string:
        template_id:
        template_hash:

        xslt_type:
        kwargs: dict
            Other keyword arguments are passed to the XSLT object as parameters

    Returns:
        HTML

    """
    try:
        try:
            if xslt_type not in (XSLType.type_list, XSLType.type_detail):
                raise Exception("XSLT Type unknown. Default xslt will be used.")
            if xsl_transform_id:
                xsl_transformation = xsl_transformation_api.get_by_id(xsl_transform_id)
            elif template_id or template_hash:
                if template_id:
                    template_xsl_rendering = (
                        template_xsl_rendering_api.get_by_template_id(template_id)
                    )
                else:
                    template_xsl_rendering = (
                        template_xsl_rendering_api.get_by_template_hash(template_hash)
                    )

                if xslt_type == XSLType.type_list:
                    xsl_transformation = template_xsl_rendering.list_xslt
                else:
                    xsl_transformation = template_xsl_rendering.default_detail_xslt
            else:
                raise Exception(
                    "No template information provided. Default xslt will be used."
                )

            xslt_string = xsl_transformation.content

        except (Exception, exceptions.DoesNotExist):
            default_xslt_path = finders.find(DEFAULT_DATA_RENDERING_XSLT)
            xslt_string = read_file_content(default_xslt_path)

        return xsl_transform(xml_string, xslt_string, **kwargs)
    except Exception as e:
        print(f"Exception xml_string: {format_exc()}")
        return xml_string