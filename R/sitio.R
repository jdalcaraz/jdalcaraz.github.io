# Construye el contenido de la página (perfil + intereses + formación +
# contadores + publicaciones) a partir de los archivos de datos/.
# Se llama desde index.qmd (español) y en/index.qmd (inglés).

library(htmltools)

.raiz <- function() Sys.getenv("QUARTO_PROJECT_DIR", ".")
source(file.path(.raiz(), "R", "metadatos.R"), encoding = "UTF-8")

.orden_tipos <- c(articulo = 1, datos = 2, libro = 3, congreso = 4)

.anio <- function(x) {
  a <- x$anio
  if (is.null(a) || length(a) == 0 || is.na(a)) 0L else as.integer(a)
}

.iconos <- c(orcid = "bi-person-vcard", scholar = "bi-mortarboard",
             researchgate = "bi-people", linkedin = "bi-linkedin",
             github = "bi-github", email = "bi-envelope", web = "bi-globe")

.recortar <- function(txt, max = 280) {
  if (is.null(txt) || !nzchar(txt)) return(NULL)
  txt <- trimws(sub("^(Abstract|Resumen|Summary)[:.]?\\s*", "", txt, ignore.case = TRUE))
  frases <- strsplit(txt, "(?<=[.!?])\\s+", perl = TRUE)[[1]]
  out <- frases[1]
  for (f in frases[-1]) {
    if (nchar(out) + nchar(f) + 1 > max) break
    out <- paste(out, f)
  }
  if (nchar(out) > max * 1.4) out <- sub("\\s+\\S*$", "", substr(out, 1, max))
  if (nchar(out) < nchar(txt)) out <- paste0(out, " […]")
  out
}

.resaltar_autor <- function(autores, variantes) {
  autores <- htmlEscape(autores)
  for (v in variantes) {
    autores <- gsub(paste0("(", v, "[^,]*)"), "<strong>\\1</strong>", autores, perl = TRUE)
  }
  HTML(autores)
}

preparar_publicaciones <- function(dias_validez = 7) {
  pubs <- yaml::read_yaml(file.path(.raiz(), "datos", "publicaciones.yml"))
  dir_cache <- file.path(.raiz(), "datos", "cache")
  cat("[metadatos] Clave OpenAlex configurada:",
      if (nzchar(Sys.getenv("OPENALEX_API_KEY"))) "sí" else "no", "\n", file = stderr())
  lapply(pubs, function(p) {
    if (!is.null(p$doi)) {
      m <- obtener_metadatos(p$doi, dir_cache, dias_validez)
      if (is.null(m)) {  # sin conexión y sin caché: se muestra solo el DOI
        m <- list(doi = p$doi, titulo = p$doi, anio = p$anio %||% NA_integer_)
      }
      if (!is.null(p$revista)) m$revista <- p$revista
      if (!is.null(p$titulo)) m$titulo <- p$titulo  # título corregido a mano (p. ej., si la editorial lo da en mayúsculas)
      fuente <- paste0(
        if (!is.null(m$revista)) paste0("<em>", htmlEscape(m$revista), "</em>") else "",
        if (!is.null(m$volumen)) paste0(" ", htmlEscape(m$volumen)) else "",
        if (!is.null(m$numero)) paste0("(", htmlEscape(m$numero), ")") else "",
        if (!is.null(m$paginas)) paste0(": ", htmlEscape(m$paginas)) else ""
      )
      list(tipo = p$tipo, anio = m$anio, autores = m$autores %||% "",
           titulo = m$titulo, fuente = HTML(fuente), resumen = .recortar(m$resumen),
           doi = p$doi, url = paste0("https://doi.org/", p$doi), bibtex = m$bibtex,
           citas = m$citas, citantes = m$citantes, pdf = m$pdf)
    } else {
      list(tipo = p$tipo, anio = as.integer(p$anio), autores = p$autores,
           titulo = p$titulo, fuente = p$fuente, resumen = NULL,
           doi = NULL, url = p$url, bibtex = NULL, citas = NULL, pdf = NULL)
    }
  })
}

html_perfil <- function(perfil, idioma, prefijo = "") {
  enlaces <- c(
    perfil$enlaces,
    list(list(icono = "email", texto = "Email", url = paste0("mailto:", perfil$email)),
         list(icono = "web", texto = "CUD", url = perfil$web_centro))
  )
  div(class = "perfil",
    img(class = "foto", src = paste0(prefijo, perfil$foto), alt = perfil$nombre),
    h1(class = "nombre", perfil$nombre),
    div(class = "afiliacion",
      div(perfil$departamento[[idioma]]),
      div(strong(perfil$centro)),
      div(class = "direccion", perfil$direccion)
    ),
    div(class = "enlaces",
      lapply(enlaces, function(e) {
        a(class = "enlace", href = e$url, target = "_blank", rel = "noopener",
          tags$i(class = paste("bi", .iconos[[e$icono]])), e$texto)
      })
    ),
    img(class = "logo", src = paste0(prefijo, perfil$logo), alt = "Logo CUD")
  )
}

html_contadores <- function(pubs, t) {
  n <- function(tp) sum(vapply(pubs, function(x) identical(x$tipo, tp), logical(1)))
  citas <- sum(unlist(lapply(pubs, `[[`, "citas")), na.rm = TRUE)
  caja <- function(valor, texto) div(class = "contador", div(class = "valor", valor), div(class = "texto", texto))
  div(class = "contadores",
      caja(n("articulo"), t$contadores$articulo),
      caja(n("congreso"), t$contadores$congreso),
      caja(citas, t$contadores$citas))
}

html_publicaciones <- function(pubs, t, variantes) {
  orden <- order(-vapply(pubs, .anio, integer(1)),
                 vapply(pubs, function(x) .orden_tipos[[x$tipo]], numeric(1)))
  pubs <- pubs[orden]
  anios <- unique(vapply(pubs, .anio, integer(1)))

  filtros <- div(class = "filtros",
    lapply(names(t$filtros), function(k) {
      tags$button(class = paste("filtro", if (k == "todos") "activo"),
                  `data-filtro` = k, t$filtros[[k]])
    })
  )

  tarjeta <- function(pb) {
    acciones <- tagList(
      if (!is.null(pb$url)) a(class = "boton", href = pb$url, target = "_blank", rel = "noopener",
                             tags$i(class = "bi bi-box-arrow-up-right"), if (!is.null(pb$doi)) "DOI" else "Link"),
      if (!is.null(pb$bibtex)) tags$button(class = "boton ver-bibtex", type = "button",
                                           tags$i(class = "bi bi-quote"), "BibTeX"),
      if (length(pb$citantes) > 0)
        tags$button(class = "boton ver-citas", type = "button",
                    tags$i(class = "bi bi-chat-quote"), paste0(t$citas, ": ", pb$citas))
      else if (!is.null(pb$citas)) span(class = "citas", paste0(t$citas, ": ", pb$citas))
    )
    con_altmetric <- !is.null(pb$doi) && pb$tipo == "articulo"
    tags$article(class = if (con_altmetric) "pub con-altmetric" else "pub", `data-tipo` = pb$tipo,
      span(class = paste("etiqueta", pb$tipo), t$filtros[[pb$tipo]]),
      h4(class = "pub-titulo", pb$titulo),
      p(class = "pub-autores", .resaltar_autor(pb$autores, variantes)),
      p(class = "pub-fuente", pb$fuente),
      if (!is.null(pb$resumen)) p(class = "pub-resumen", pb$resumen),
      div(class = "pub-acciones", acciones),
      if (!is.null(pb$bibtex)) div(class = "bibtex-caja", hidden = NA,
        tags$pre(pb$bibtex),
        tags$button(class = "boton copiar", type = "button", `data-copiado` = t$copiado, t$copiar)),
      if (length(pb$citantes) > 0) div(class = "citantes-caja", hidden = NA,
        p(class = "citantes-titulo", t$titulo_citantes),
        tags$ol(lapply(pb$citantes, function(cc) tags$li(
          paste0(cc$autores, " (", cc$anio %||% "s.f.", "). ", cc$titulo, ".",
                 if (!is.null(cc$revista)) paste0(" ", cc$revista, ".") else "")
        )))),
      if (con_altmetric)
        div(class = "altmetric-embed", `data-badge-type` = "donut",
            `data-doi` = pb$doi, `data-hide-no-mentions` = "true")
    )
  }

  tagList(
    filtros,
    lapply(anios, function(y) {
      del_anio <- Filter(function(x) identical(.anio(x), y), pubs)
      tags$section(class = "anio", h3(if (y == 0L) "—" else y), lapply(del_anio, tarjeta))
    }),
    p(class = "nota", t$pie_citas)
  )
}

construir_web <- function(idioma = "es", prefijo = "") {
  perfil <- yaml::read_yaml(file.path(.raiz(), "datos", "perfil.yml"))
  t <- yaml::read_yaml(file.path(.raiz(), "datos", "textos.yml"))[[idioma]]
  pubs <- preparar_publicaciones()
  div(class = "grid",
    div(class = "g-col-12 g-col-md-4", html_perfil(perfil, idioma, prefijo)),
    div(class = "g-col-12 g-col-md-8 contenido",
      tags$section(id = "biografia", h2(t$titulo_intereses),
                   lapply(strsplit(t$intereses, "\n+")[[1]], p)),  # un párrafo por línea en blanco
      tags$section(id = "formacion", h2(t$titulo_formacion),
                   tags$ul(lapply(t$formacion, tags$li))),
      html_contadores(pubs, t),
      tags$section(id = "publicaciones", h2(t$titulo_publicaciones),
                   html_publicaciones(pubs, t, perfil$variantes_autor))
    ),
    tags$script(src = paste0(prefijo, "js/filtros.js"))
  )
}
