# Entrega 9 – BI con Metabase

Tablero **"Mundial 2026 - Entrega 9 (BI)"**, armado en Metabase (versión v0.65.7.1 OSS) sobre las vistas del script `21_Vistas_BI.sql`.

## Qué muestra

| Elemento | Tipo | Vista de origen |
| --- | --- | --- |
| Goles del torneo | Indicador | `rpt.vw_BI_Goleadores` |
| Ingresos publicitarios (USD) | Indicador | `rpt.vw_BI_IngresosPublicidad_Sede` |
| Tarjetas mostradas | Indicador | `rpt.vw_BI_Tarjetas_Seleccion` |
| Top 10 goleadores | Barras horizontales | `rpt.vw_BI_Goleadores` |
| Tarjetas por selección | Barras apiladas (amarilla / doble amarilla / roja directa) | `rpt.vw_BI_Tarjetas_Seleccion` |
| Ingresos publicitarios por sede (USD) | Barras | `rpt.vw_BI_IngresosPublicidad_Sede` |

Captura del tablero: `doc/Entrega9_Metabase.pdf`.

## Seguridad

Metabase se conecta con el login SQL **`metabase_bi`**, que solo tiene `SELECT` sobre el esquema `rpt`. No puede leer ni modificar las tablas de `op` ni de `cfg`. Las vistas acceden a esas tablas porque tienen el mismo dueño (`dbo`): es el mismo *ownership chaining* que usan los roles de la Entrega 8.

## Requisitos del servidor (se configuran una sola vez)

1. **Autenticación mixta.** En SSMS: clic derecho en el servidor → Properties → Security → *SQL Server and Windows Authentication mode*.
2. **TCP/IP habilitado en el puerto 1433.** En SQL Server Configuration Manager: SQL Server Network Configuration → Protocols for MSSQLSERVER → TCP/IP → Enable.
3. **Reiniciar el servicio SQL Server (MSSQLSERVER)**, para que tomen efecto los dos cambios anteriores.
4. **Crear el login** (es del servidor, así que no se borra al recrear la base):
   ```sql
   CREATE LOGIN metabase_bi WITH PASSWORD = N'<contraseña>', CHECK_POLICY = ON, DEFAULT_DATABASE = Mundial2026;
   ```
   El usuario dentro de la base y su permiso los crea el script 21.

## Cómo levantarlo

1. Requisito: Java 21 o superior.
2. Ejecutar `metabase.jar`, con doble clic o con `java -jar metabase.jar`. Se descarga de https://www.metabase.com/start/oss/jar. No está en el repo porque pesa 700 MB.
3. Esperar alrededor de 1 minuto y abrir http://localhost:3000.
4. En la configuración inicial, agregar la base de datos **SQL Server**:
   - Host: `localhost`
   - Port: `1433`
   - Database name: `Mundial2026`
   - Username: `metabase_bi`
   - Password: la del login
   - SSL: apagado

## Consultas de cada gráfico

Para recrear el tablero en otra instalación: **New → SQL query**, sobre la base Mundial 2026.

```sql
-- Top 10 goleadores (Row chart: X = Jugador, Y = Goles)
SELECT TOP 10 CONCAT(Jugador, ' (', Seleccion, ')') AS Jugador, Goles
FROM rpt.vw_BI_Goleadores ORDER BY Goles DESC, Jugador;

-- Tarjetas por selección (Bar chart apilado)
SELECT Seleccion, Amarillas, DobleAmarilla AS [Doble amarilla], RojasDirectas AS [Roja directa]
FROM rpt.vw_BI_Tarjetas_Seleccion ORDER BY TotalTarjetas DESC;

-- Ingresos publicitarios por sede (Bar chart: X = Sede, Y = IngresosUSD)
SELECT Sede, IngresosUSD, IngresosARS, Partidos, Exhibiciones
FROM rpt.vw_BI_IngresosPublicidad_Sede ORDER BY IngresosUSD DESC;

-- Indicadores (Number)
SELECT SUM(Goles) AS Goles FROM rpt.vw_BI_Goleadores;
SELECT SUM(IngresosUSD) AS IngresosUSD FROM rpt.vw_BI_IngresosPublicidad_Sede;
SELECT SUM(TotalTarjetas) AS Tarjetas FROM rpt.vw_BI_Tarjetas_Seleccion;
```
