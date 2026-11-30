# GestoPagoMovil

Aplicación móvil oficial de **GestoPago** desarrollada en **Flutter** con Material 3 y un Design System propio alineado a la paleta e interfaces de `GestoPagoWeb`.

## Características principales

- **Autenticación y seguridad:** Login en 2 pasos con 2FA TOTP (Google Authenticator, modal QR, botón `otpauth://` y código de respaldo por correo), **sesión única simultánea (`MOVIL` vs `WEB`)** con confirmación de cierre remoto (`HTTP 409`), revalidación al reanudar la app, JWT cifrado en Android Keystore (`flutter_secure_storage`) y desbloqueo biométrico / PIN (`local_auth`).
- **Onboarding y perfil:** Registro de clientes en 4 pasos con autocompletado SEPOMEX por código postal, formato monetario con comas, recuperación de contraseña y reactivación de cuenta.
- **Operaciones del cliente:** Cuentas bancarias e ingreso de saldo, historial de depósitos, catálogo con filtros en cascada y monto abierto, **carrito sincronizado en PostgreSQL con regla híbrida (Opción A)**, pagos por lote autorizados con TOTP e historial con conciliación.
- **Comprobantes PDF nativos:** Generación, vista previa y compartición nativa de comprobantes profesionales de transacciones y depósitos.
- **Panel Administrador:** Gestión completa de KPIs, clientes, usuarios/roles, cuentas, catálogo y monitoreo global de transacciones.

## Requisitos previos

- Flutter SDK `3.44+` (Dart `3.12+`)
- Android Studio / Android SDK para compilar y ejecutar en dispositivo o emulador
- Backend `Prueba-GestoPago` activo (local o en Render)

## Ejecución y compilación

```bash
# Instalar dependencias
flutter pub get

# Ejecutar en emulador Android (apunta por defecto a http://10.0.2.2:8081)
flutter run

# Ejecutar en celular físico conectado a la misma red Wi-Fi (backend local)
flutter run --dart-define=API_BASE_URL=http://TU_IP_LOCAL:8081

# Ejecutar apuntando a Render en desarrollo/pruebas
flutter run --dart-define=API_BASE_URL=https://tu-servicio.onrender.com

# Compilar APK de producción apuntando a Render (HTTPS)
flutter build apk --release --dart-define=API_BASE_URL=https://tu-servicio.onrender.com

# Analizador estático y pruebas unitarias
flutter analyze
flutter test
```
