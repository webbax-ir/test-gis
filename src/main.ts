import "./style.css";
import "@arcgis/map-components/components/arcgis-map";
import "@arcgis/map-components/components/arcgis-zoom";
import Map from "@arcgis/core/Map.js";
import MapView from "@arcgis/core/views/MapView.js";
import WMSLayer from "@arcgis/core/layers/WMSLayer.js";

const wmsUrl = `${import.meta.env.VITE_GEOSERVER_URL}/wms`;
console.log(wmsUrl);

const layer = new WMSLayer({
  url: wmsUrl,
  sublayers: [{ name: "all" }]
});

const map = new Map({
  basemap: "streets-vector",
  layers: [layer]
});

const view = new MapView({
  container: "viewDiv",
  map: map,
  zoom: 4,
  center: [-100, 40] // USA
});

