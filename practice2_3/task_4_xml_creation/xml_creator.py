from pathlib import Path
import xml.etree.ElementTree as ET

units = [
    {"Name": "Training A", "Quantity": 24, "Status": "Active"},
    {"Name": "Training B", "Quantity": 18, "Status": "Active"},
    {"Name": "Training C", "Quantity": 12, "Status": "Inactive"}
]

root = ET.Element("Units")
for unit in units:
    element = ET.SubElement(root, "Unit")
    for key, value in unit.items():
        ET.SubElement(element, key).text = str(value)

tree = ET.ElementTree(root)
ET.indent(tree, space="  ")
tree.write(Path(__file__).with_name("unit_data.xml"),
           encoding="utf-8", xml_declaration=True)
