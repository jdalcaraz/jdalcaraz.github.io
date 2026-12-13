# Descarga y guarda en caché los metadatos de cada DOI.
# Fuentes:
#   - doi.org (negociación de contenido): metadatos CSL-JSON y BibTeX
#     oficiales de la editorial (Crossref) o del repositorio (DataCite).
#   - OpenAlex (api.openalex.org): número de citas, resumen si la editorial
#     no lo da y enlace legal a PDF en acceso abierto.
# Si una descarga falla se usa la última copia guardada en caché.

`%||%` <- function(a, b) if (is.null(a) || length(a) == 0) b else a

.peticion <- function(url, accept = NULL, consulta = list()) {
  req <- httr2::request(url) |>
    httr2::req_user_agent("portafolio-academico-quarto (R httr2)") |>
    httr2::req_timeout(30) |>
    httr2::req_retry(max_tries = 3)
  if (!is.null(accept)) req <- httr2::req_headers(req, Accept = accept)
  if (length(consulta)) req <- httr2::req_url_query(req, !!!consulta)
  httr2::req_perform(req)
}

.fichero_cache <- function(doi, dir_cache) {
  file.path(dir_cache, paste0(gsub("[^A-Za-z0-9]+", "_", tolower(doi)), ".rds"))
}

.sin_etiquetas <- function(x) {
  if (is.null(x)) return(NULL)
  x <- gsub("<[^>]+>", " ", x)
  x <- gsub("\\s+", " ", x)
  # Las editoriales a veces envían entidades HTML (p. ej. "Parasites &amp; Vectors")
  ent <- c("&amp;" = "&", "&lt;" = "<", "&gt;" = ">", "&quot;" = "\"", "&#39;" = "'", "&apos;" = "'")
  for (k in names(ent)) x <- gsub(k, ent[[k]], x, fixed = TRUE)
  trimws(x)
}

.resumen_openalex <- function(indice) {
  if (is.null(indice) || length(indice) == 0) return(NULL)
  pos <- unlist(indice, use.names = FALSE)
  palabras <- rep(names(indice), lengths(indice))
  paste(palabras[order(pos)], collapse = " ")
}

# Trabajos que citan un artículo, según OpenAlex (más recientes primero).
.citantes <- function(id_oa, clave = "") {
  if (is.null(id_oa)) return(NULL)
  wid <- sub(".*/", "", id_oa)
  # Paginación con `page` (la de `cursor` exige clave API en OpenAlex).
  lista <- list(); pagina <- 1
  repeat {
    q <- list(filter = paste0("cites:", wid), per_page = 200, page = pagina,
              sort = "publication_year:desc",
              select = "display_name,publication_year,authorships,primary_location")
    if (nzchar(clave)) q$api_key <- clave
    j <- .peticion("https://api.openalex.org/works", consulta = q) |>
      httr2::resp_body_json(simplifyVector = FALSE)
    for (w in j$results) {
      nombres <- vapply(w$authorships %||% list(),
                        function(a) a$author$display_name %||% "", character(1))
      autores <- if (length(nombres) > 3) paste0(paste(nombres[1:3], collapse = ", "), " et al.")
                 else paste(nombres, collapse = ", ")
      lista[[length(lista) + 1]] <- list(
        autores = autores,
        anio = w$publication_year,
        titulo = .sin_etiquetas(w$display_name),
        revista = .sin_etiquetas(w$primary_location$source$display_name)
      )
    }
    if (length(j$results) < 200 || pagina >= 20) break
    pagina <- pagina + 1
  }
  lista
}

descargar_metadatos <- function(doi) {
  url_doi <- paste0("https://doi.org/", doi)

  # 1.º doi.org; si falla (p. ej. DOIs de DataCite como figshare o Digital.CSIC),
  # se prueba directamente la API de DataCite.
  url_dc <- function(formato) paste0("https://api.datacite.org/dois/", formato, "/", doi)
  csl <- tryCatch(
    .peticion(url_doi, accept = "application/vnd.citationstyles.csl+json") |>
      httr2::resp_body_json(simplifyVector = FALSE),
    error = function(e) {
      cat("[metadatos] doi.org falló para ", doi, ": ", conditionMessage(e), "\n", file = stderr())
      .peticion(url_dc("application/vnd.citationstyles.csl+json")) |>
        httr2::resp_body_json(simplifyVector = FALSE)
    }
  )

  bib <- tryCatch(
    .peticion(url_doi, accept = "application/x-bibtex") |> httr2::resp_body_string(),
    error = function(e) tryCatch(
      .peticion(url_dc("application/x-bibtex")) |> httr2::resp_body_string(),
      error = function(e2) NULL)
  )

  clave <- Sys.getenv("OPENALEX_API_KEY")  # opcional: las consultas por DOI son gratuitas
  oa <- tryCatch(
    .peticion(paste0("https://api.openalex.org/works/doi:", doi),
              consulta = if (nzchar(clave)) list(api_key = clave) else list()) |>
      httr2::resp_body_json(simplifyVector = FALSE),
    error = function(e) NULL
  )

  autores <- vapply(csl[["author"]] %||% list(), function(a) {
    if (!is.null(a$literal)) return(a$literal)
    iniciales <- paste(substr(strsplit(a$given %||% "", "[ .-]+")[[1]], 1, 1), collapse = "")
    trimws(paste(a$family %||% "", iniciales))
  }, character(1))

  partes_fecha <- csl[["issued"]]$`date-parts`[[1]] %||% csl[["published"]]$`date-parts`[[1]]
  titulo <- csl[["title"]]; if (is.list(titulo)) titulo <- titulo[[1]]
  revista <- csl[["container-title"]]; if (is.list(revista)) revista <- revista[[1]] %||% NULL
  if (is.null(revista) || !nzchar(revista)) revista <- csl[["publisher"]]
  revista <- .sin_etiquetas(revista)

  resumen <- .sin_etiquetas(csl[["abstract"]]) %||%
    .resumen_openalex(oa$abstract_inverted_index)

  citantes <- tryCatch(.citantes(oa$id, clave), error = function(e) {
    warning("No se pudo descargar la lista de citas de ", doi, ": ", conditionMessage(e))
    NULL
  })

  pdf <- NULL
  if (isTRUE(oa$open_access$is_oa)) pdf <- oa$best_oa_location$pdf_url

  list(
    doi = doi,
    anio = as.integer(partes_fecha[[1]] %||% NA),
    autores = paste(autores, collapse = ", "),
    titulo = .sin_etiquetas(titulo),
    revista = revista,
    volumen = csl[["volume"]],
    numero = csl[["issue"]],  # [[ ]] exacto: `$` confundía "issue" con "issued" (la fecha)
    paginas = csl[["page"]] %||% csl[["article-number"]],
    resumen = resumen,
    bibtex = bib,
    citas = oa$cited_by_count,
    citantes = citantes,
    pdf = pdf,
    descargado = Sys.time()
  )
}

obtener_metadatos <- function(doi, dir_cache, dias_validez = 7) {
  dir.create(dir_cache, showWarnings = FALSE, recursive = TRUE)
  f <- .fichero_cache(doi, dir_cache)
  previo <- if (file.exists(f)) readRDS(f) else NULL
  if (!is.null(previo) &&
      difftime(Sys.time(), previo$descargado, units = "days") < dias_validez) {
    return(previo)
  }
  nuevo <- tryCatch(descargar_metadatos(doi), error = function(e) {
    cat("[metadatos] SIN DATOS para ", doi, ": ", conditionMessage(e), "\n", file = stderr())
    NULL
  })
  if (is.null(nuevo)) return(previo)
  saveRDS(nuevo, f)
  nuevo
}
