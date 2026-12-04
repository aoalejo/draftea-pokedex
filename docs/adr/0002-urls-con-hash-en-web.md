# URLs con `#` en la web

La web usa URLs con hash (`/#/pokemon/25`) en lugar de rutas limpias. El service worker que genera Flutter solo sirve `index.html` sin red para `/` y para URLs con `#`; con rutas limpias, recargar un detalle sin red falla, y D3 exige que funcione. Además, la build se puede servir desde cualquier servidor estático, sin reglas de redirección.

## Considered Options

- **Rutas limpias con un service worker propio,** que sirva `index.html` en cualquier navegación sin red, y un servidor que redirija todo a `index.html`. Es más trabajo y más riesgo para el timebox.
- **Rutas limpias aceptando que la recarga sin red funcione solo en `/`.** No cumple D3.
