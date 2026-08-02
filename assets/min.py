import json
from pyproj import Transformer

input_file = "123.geojson"
output_file = "worldSimple.geojson"

# Change this if your source CRS is different
source_crs = "EPSG:3857"
target_crs = "EPSG:4326"

transformer = Transformer.from_crs(
    source_crs,
    target_crs,
    always_xy=True
)

def convert_coords(coords):
    """
    Recursively converts GeoJSON coordinates:
    [x, y] -> [longitude, latitude]
    """
    if isinstance(coords[0], (int, float)):
        lon, lat = transformer.transform(coords[0], coords[1])
        return [lon, lat]

    return [convert_coords(c) for c in coords]


with open(input_file, "r", encoding="utf-8") as f:
    data = json.load(f)

# Remove invalid features and MultiPolygons
data["features"] = [
    feature for feature in data["features"]
    if feature.get("geometry") is not None
    and feature["geometry"].get("type") != "MultiPolygon"
]

# Convert coordinates
for feature in data["features"]:
    geometry = feature["geometry"]
    geometry["coordinates"] = convert_coords(
        geometry["coordinates"]
    )

# Update CRS metadata
data["crs"] = {
    "type": "name",
    "properties": {
        "name": "EPSG:4326"
    }
}

with open(output_file, "w", encoding="utf-8") as f:
    json.dump(data, f, ensure_ascii=False)

print(f"Done! Kept {len(data['features'])} features.")