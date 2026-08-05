#!/usr/bin/env python3
"""
extract_countries.py

Extracts all unique country names from a GeoJSON FeatureCollection.

Usage:
    python extract_countries.py input.geojson
    python extract_countries.py input.geojson -o countries.txt
    python extract_countries.py input.geojson -f COUNTRY --sort
"""

import argparse
import json
import sys


def load_geojson(path):
    with open(path, "r", encoding="utf-8") as f:
        return json.load(f)


def extract_countries(geojson_data, field="COUNTRY"):
    """
    Walks every feature in the FeatureCollection and pulls out the
    value found in properties[field] (default: "COUNTRY").
    Returns a set of unique country names (falsy/missing values skipped).
    """
    features = geojson_data.get("features", [])
    countries = set()

    for feature in features:
        props = feature.get("properties", {}) or {}
        country = props.get(field)
        if country:
            countries.add(country.strip())

    return countries


def main():
    parser = argparse.ArgumentParser(description="Extract country names from a GeoJSON file.")
    parser.add_argument("input", help="Path to the input .geojson/.json file")
    parser.add_argument(
        "-f", "--field",
        default="COUNTRY",
        help="Property key holding the country name (default: COUNTRY)",
    )
    parser.add_argument(
        "-o", "--output",
        help="Optional path to write the list of countries (one per line). "
             "If omitted, prints to stdout.",
    )
    parser.add_argument(
        "--sort",
        action="store_true",
        help="Sort the countries alphabetically before output",
    )
    args = parser.parse_args()

    try:
        data = load_geojson(args.input)
    except FileNotFoundError:
        sys.exit(f"Error: file not found: {args.input}")
    except json.JSONDecodeError as e:
        sys.exit(f"Error: invalid JSON in {args.input}: {e}")

    countries = extract_countries(data, field=args.field)

    if not countries:
        sys.exit(f"No countries found using field '{args.field}'. "
                  f"Check that this key exists in your features' properties.")

    result = sorted(countries) if args.sort else list(countries)

    if args.output:
        with open(args.output, "w", encoding="utf-8") as f:
            f.write("\n".join(result) + "\n")
        print(f"Wrote {len(result)} unique countries to {args.output}")
    else:
        for c in result:
            print(c)
        print(f"\nTotal unique countries: {len(result)}", file=sys.stderr)


if __name__ == "__main__":
    main()