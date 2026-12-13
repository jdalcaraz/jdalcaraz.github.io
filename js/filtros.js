// Filtros por tipo de publicación y botón "Copiar" del BibTeX.
document.addEventListener("DOMContentLoaded", function () {
  const botones = document.querySelectorAll(".filtro");
  botones.forEach(function (b) {
    b.addEventListener("click", function () {
      botones.forEach(function (x) { x.classList.remove("activo"); });
      b.classList.add("activo");
      const f = b.dataset.filtro;
      document.querySelectorAll(".pub").forEach(function (p) {
        p.hidden = !(f === "todos" || p.dataset.tipo === f);
      });
      document.querySelectorAll("section.anio").forEach(function (s) {
        s.hidden = s.querySelectorAll(".pub:not([hidden])").length === 0;
      });
    });
  });
  document.querySelectorAll(".ver-bibtex").forEach(function (b) {
    b.addEventListener("click", function () {
      const caja = b.closest(".pub").querySelector(".bibtex-caja");
      caja.hidden = !caja.hidden;
    });
  });
  document.querySelectorAll(".ver-citas").forEach(function (b) {
    b.addEventListener("click", function () {
      const caja = b.closest(".pub").querySelector(".citantes-caja");
      caja.hidden = !caja.hidden;
    });
  });
  document.querySelectorAll(".copiar").forEach(function (b) {
    b.addEventListener("click", function () {
      const texto = b.parentElement.querySelector("pre").innerText;
      navigator.clipboard.writeText(texto).then(function () {
        const antes = b.innerText;
        b.innerText = b.dataset.copiado;
        setTimeout(function () { b.innerText = antes; }, 1500);
      });
    });
  });
});
