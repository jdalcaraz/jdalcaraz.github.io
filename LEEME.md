# Portafolio académico de Juan Diego Alcaraz Hernández (sitio v16)

Web hecha con Quarto + R. Todo el contenido está en `datos/`:

| Archivo | Qué contiene |
|---|---|
| `datos/perfil.yml` | Nombre, afiliación, foto, logo y enlaces |
| `datos/textos.yml` | Textos en español (`es`) e inglés (`en`): intereses, formación, etiquetas |
| `datos/publicaciones.yml` | Lista de trabajos. Con DOI basta con `doi` y `tipo` |

## Verla en tu ordenador

1. Instala Quarto (https://quarto.org/docs/get-started/) y reinicia RStudio.
2. En la consola de R, instala los paquetes (solo la primera vez):
   `install.packages(c("rmarkdown", "knitr", "htmltools", "yaml", "httr2"))`
3. Descomprime esta carpeta, ábrela en RStudio (*File → Open Project in New Session* o abre `index.qmd`).
4. En la pestaña *Terminal*, dentro de la carpeta, escribe: `quarto preview`
   Se abrirá el navegador con la web. La primera vez tarda un poco porque descarga los datos de cada DOI (necesita internet); después se guardan en `datos/cache/` durante 7 días.

## Añadir una publicación

Añade una línea en `datos/publicaciones.yml`, por ejemplo:
`- {tipo: articulo, doi: "10.xxxx/xxxxx"}`
y vuelve a generar la web.

## Notas
- Citas: OpenAlex. BibTeX y datos del artículo: doi.org (editorial). Resumen: primeras frases del oficial, sin modificar.
- Sin botón de PDF (decisión del 2026-12-12).
- Badge de Altmetric: solo en artículos con DOI y con menciones.
- Publicada en https://jdalcaraz.github.io (repositorio público, GitHub Pages).

## Generarla y publicarla en GitHub (sin R en tu ordenador)
Cada vez que se sube un cambio a la rama `main`, GitHub genera la web y la
publica en https://jdalcaraz.github.io (`.github/workflows/generar.yml`).
Además se regenera sola cada lunes por la mañana para actualizar las citas.
GitHub desactiva esta tarea si el repositorio pasa 60 días sin cambios: se reactiva en Actions.
Requisito (una sola vez): Settings → Pages → Source = **GitHub Actions**.
Para ver cómo fue: pestaña **Actions** → última ejecución "Generar y publicar web".
