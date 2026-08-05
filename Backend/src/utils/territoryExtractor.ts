interface GeoJsonFeature {
  type: string;
  geometry: {
    type: string;
    coordinates: unknown;
  };
  properties: {
    COUNTRY: string;
    [key: string]: unknown;
  };
  id: number | string;
}

interface GeoJsonFeatureCollection {
  type: string;
  features: GeoJsonFeature[];
}

/**
 * Builds a map of polygonId -> country from a GeoJSON FeatureCollection.
 *
 * @param geojson - the parsed GeoJSON FeatureCollection
 * @returns a record where keys are feature ids and values are country names
 */
export function getPolygonIdToCountryMap(
  geojson: GeoJsonFeatureCollection,
): Record<string, string> {
  return geojson.features.reduce<Record<string, string>>((acc, feature) => {
    if (feature?.id !== undefined && feature?.properties?.COUNTRY) {
      acc[feature.id] = feature.properties.COUNTRY;
    }
    return acc;
  }, {});
}
