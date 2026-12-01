/**
 * Cloud Functions de URBO.
 *
 * enviarPush: cuando se crea una notificación para un vecino
 * (usuarios/{uid}/notificaciones/{id}), la envía como notificación push a
 * todos sus teléfonos registrados. El panel web crea esas notificaciones al
 * cambiar el estado de un reporte.
 *
 * Requiere el plan Blaze de Firebase (incluye una cuota gratuita amplia).
 * Sin esta función la app funciona igual; solo no llegan avisos push.
 */
const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { logger } = require("firebase-functions");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");

initializeApp();

// Errores que indican que el token ya no sirve (app desinstalada, etc.).
const TOKENS_INVALIDOS = new Set([
  "messaging/registration-token-not-registered",
  "messaging/invalid-registration-token",
]);

exports.enviarPush = onDocumentCreated(
  "usuarios/{uid}/notificaciones/{notificacionId}",
  async (evento) => {
    const notificacion = evento.data?.data();
    // "Reporte enviado" la genera el propio vecino desde la app: no se envía push.
    if (!notificacion || notificacion.tipo === "enviado") return;

    const refUsuario = getFirestore().doc(`usuarios/${evento.params.uid}`);
    const usuario = (await refUsuario.get()).data();
    if (!usuario || usuario.notificacionesActivas === false) return;

    const tokens = usuario.fcmTokens ?? [];
    if (tokens.length === 0) return;

    const respuesta = await getMessaging().sendEachForMulticast({
      tokens,
      notification: {
        title: notificacion.titulo ?? "URBO",
        body: notificacion.mensaje ?? "",
      },
      data: { reporteId: notificacion.reporteId ?? "" },
      android: { priority: "high" },
    });

    // Limpia los tokens de teléfonos que ya no existen.
    const invalidos = tokens.filter((_, i) => {
      const error = respuesta.responses[i].error;
      return error && TOKENS_INVALIDOS.has(error.code);
    });
    if (invalidos.length > 0) {
      await refUsuario.update({ fcmTokens: FieldValue.arrayRemove(...invalidos) });
    }
    logger.info(`Push enviado: ${respuesta.successCount} ok, ${respuesta.failureCount} con error.`);
  },
);
