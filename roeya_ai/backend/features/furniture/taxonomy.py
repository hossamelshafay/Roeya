"""Canonical furniture API category IDs; independent of the ML runtime."""
UI_CATEGORIES: list[dict[str, str]] = [
    {"id": "sofas_armchairs", "name": "Sofas & Armchairs"},
    {"id": "beds_mattresses", "name": "Beds & Mattresses"},
    {"id": "tables_chairs", "name": "Tables & Chairs"},
    {"id": "storage_organization", "name": "Storage & Organization"},
    {"id": "office_furniture", "name": "Office Furniture"},
    {"id": "kitchen_furniture", "name": "Kitchen Furniture"},
    {"id": "bathroom_furniture", "name": "Bathroom Furniture"},
    {"id": "outdoor_furniture", "name": "Outdoor Furniture"},
    {"id": "kids_furniture", "name": "Kids Furniture"},
    {"id": "lighting", "name": "Lighting"},
    {"id": "rugs_textiles", "name": "Rugs & Textiles"},
    {"id": "home_decor", "name": "Home Decor"},
]

UI_CATEGORY_NAMES = {c["id"]: c["name"] for c in UI_CATEGORIES}

