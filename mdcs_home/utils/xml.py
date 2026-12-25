""" Xml utils for the core applications
    Override of some functions in core_main_app.utils.xml
"""
import logging
import re
from pathlib import Path

from django.contrib.staticfiles import finders
from lxml import etree

import core_main_app.commons.exceptions as exceptions
from xml_utils.xsd_tree.xsd_tree import XSDTree

logger = logging.getLogger(__name__)

INCLUDE_SCHEME = "nexuslims:"
INCLUDE_NAME = re.compile(r"^[A-Za-z0-9_.-]+\.xsl$")

# No file reads or writes. "Network" reads stay allowed because libxslt counts
# document('') of a stylesheet parsed from a string (a string:// URI) as one;
# real network access is still impossible: the parser keeps no_network=True and
# the resolver only answers nexuslims: names.
XSLT_ACCESS = etree.XSLTAccessControl(
    read_file=False, write_file=False, create_dir=False, read_network=True, write_network=False
)


class _NexusIncludeResolver(etree.Resolver):
    """Resolve <xsl:include href="nexuslims:NAME.xsl"/> to static/nexuslims/xsl/NAME.xsl.

    Nothing else is resolved. Together with XSLT_ACCESS and the parser's
    no_network default, stylesheets cannot read other files or the network.
    """

    def resolve(self, url, pubid, context):
        if url and url.startswith(INCLUDE_SCHEME):
            name = url[len(INCLUDE_SCHEME):]
            path = finders.find(f"nexuslims/xsl/{name}") if INCLUDE_NAME.match(name) else None
            if path:
                return self.resolve_string(Path(path).read_bytes(), context)
        return None


def xsl_transform(xml_string, xslt_string, **kwargs):
    """Apply transformation to xml, allowing for parameters to the XSLT

    Args:
        xml_string:
        xslt_string:
        kwargs : dict
            Other keyword arguments are passed as parameters to the XSLT object

    Returns:

    """
    try:
        # print(f"xsl_transform - xml_string: {xml_string}")
        # print(f"xsl_transform - xslt_string: {xslt_string}")
        # print(f"xsl_transform - kwargs: {kwargs}")
        # Build the XSD and XSLT etrees
        xslt_parser = etree.XMLParser(remove_blank_text=True)
        xslt_parser.resolvers.add(_NexusIncludeResolver())
        xslt_tree = XSDTree.build_tree(xslt_string, parser=xslt_parser)
        xsd_tree = XSDTree.build_tree(xml_string)

        # print(f"xsl_transform - xslt_tree: {xslt_tree}")
        # print(f"xsl_transform - xsd_tree: {xsd_tree}")

        # Get the XSLT transformation and transform the XSD
        transform = etree.XSLT(xslt_tree, access_control=XSLT_ACCESS)
        # print(f"xsl_transform - transform: {transform}")
        transformed_tree = transform(xsd_tree, **kwargs)
        # print(f"xsl_transform - transformed_tree: {transformed_tree}")
        return str(transformed_tree)
    except Exception:
        raise exceptions.CoreError("An unexpected exception happened while transforming the XML")
