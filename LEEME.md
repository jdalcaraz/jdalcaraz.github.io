# Portafolio académico de Juan Diego Alcaraz Hernández (sitio v02)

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
- El PDF solo aparece si OpenAlex indica una copia legal en acceso abierto.
- Badge de Altmetric: solo en artículos con DOI y con menciones.
- Todavía NO está en GitHub. Se publicará en `jdalcaraz.github.io` solo con tu permiso.

## Generarla en GitHub (sin R en tu ordenador)
Cada vez que se sube un cambio a la rama `main`, GitHub genera la web
(`.github/workflows/generar.yml`). Para verla:
1. En el repositorio, pestaña **Actions** → la última ejecución "Generar web".
2. Abajo, en **Artifacts**, descarga `web` (un zip).
3. Descomprímelo y abre `index.html` con el navegador.
Esto no publica nada: el repositorio es privado y la web no está en internet.
