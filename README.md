# Metrix (iPhone) — pasos desde Windows

1. Crea una cuenta en github.com y un repositorio nuevo (puede ser privado).
2. Sube TODO el contenido de esta carpeta (Add file > Upload files). Si la carpeta oculta ".github" no se sube, usa Add file > Create new file, escribe el nombre `.github/workflows/build.yml` y pega el contenido del archivo `build.yml`.
3. Abre la pestaña Actions > "Build IPA" > Run workflow. Espera unos minutos (palomita verde).
4. Entra a esa ejecución, baja a Artifacts y descarga "Metrix-ipa". Descomprime para obtener Metrix.ipa.
5. En tu PC instala iTunes y iCloud desde apple.com (no la versión de Microsoft Store) y luego Sideloadly (sideloadly.io).
6. Conecta el iPhone por USB, abre Sideloadly, arrastra Metrix.ipa, escribe tu Apple ID y pulsa Start.
7. En el iPhone: Ajustes > General > VPN y gestión de dispositivos > confía en tu Apple ID. Si lo pide, activa Ajustes > Privacidad y seguridad > Modo desarrollador.
8. Con Apple ID gratis la app caduca a los 7 días: repite el paso 6 (con el mismo ID se conservan tus canciones).

Si Actions marca error rojo, copia el mensaje del paso que falló y mándamelo.
