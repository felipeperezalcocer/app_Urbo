import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/modelos/usuario.dart';
import '../../core/servicios/avatar_servicio.dart';
import '../../core/tema/colores.dart';
import '../../core/utilidades/errores.dart';
import '../../core/widgets/avatar.dart';
import '../navegacion.dart';

/// Foto de perfil con botón de cámara para cambiarla (pantalla "Mi perfil").
class FotoPerfilEditable extends StatefulWidget {
  const FotoPerfilEditable({super.key, required this.usuario});

  final Usuario usuario;

  @override
  State<FotoPerfilEditable> createState() => _FotoPerfilEditableState();
}

/// Opciones del menú de la foto.
enum _OpcionFoto { camara, galeria, quitar }

class _FotoPerfilEditableState extends State<FotoPerfilEditable> {
  bool _guardando = false;

  /// Muestra las opciones y aplica la elegida.
  Future<void> _cambiar() async {
    final uid = widget.usuario.uid;
    final tieneFoto = AvatarServicio.instancia.foto(uid).value != null;
    final opcion = await showModalBottomSheet<_OpcionFoto>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (contexto) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text('Foto de perfil', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              ),
              const _Opcion(icono: Icons.photo_camera_outlined, texto: 'Tomar foto', valor: _OpcionFoto.camara),
              const _Opcion(
                icono: Icons.photo_library_outlined,
                texto: 'Elegir de la galería',
                valor: _OpcionFoto.galeria,
              ),
              if (tieneFoto)
                const _Opcion(
                  icono: Icons.delete_outline_rounded,
                  texto: 'Quitar foto',
                  valor: _OpcionFoto.quitar,
                  color: UrboColores.rojo,
                ),
            ],
          ),
        ),
      ),
    );
    if (opcion == null || !mounted) return;

    setState(() => _guardando = true);
    try {
      if (opcion == _OpcionFoto.quitar) {
        await AvatarServicio.instancia.quitar(uid);
        mostrarMensaje('Foto eliminada.');
        return;
      }
      // La imagen se reduce a 400 px y se comprime: pesa unos 30 KB.
      final archivo = await ImagePicker().pickImage(
        source: opcion == _OpcionFoto.camara ? ImageSource.camera : ImageSource.gallery,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 75,
        requestFullMetadata: false,
      );
      if (archivo == null) return; // el vecino canceló
      final confirmado = await AvatarServicio.instancia.guardar(uid, await archivo.readAsBytes());
      mostrarMensaje(
        confirmado ? 'Foto actualizada.' : 'Conexión lenta o sin internet: tu foto se guardará automáticamente.',
      );
    } catch (e) {
      mostrarMensaje(mensajeDeError(e));
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.usuario;
    return Center(
      child: Semantics(
        button: true,
        label: 'Cambiar foto de perfil',
        child: GestureDetector(
          onTap: _guardando ? null : _cambiar,
          child: Stack(
            children: [
              Avatar(uid: u.uid, iniciales: u.iniciales, radio: 48, fondo: UrboColores.negro, colorTexto: Colors.white),
              if (_guardando)
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: Colors.black45, shape: BoxShape.circle),
                    child: Center(
                      child: SizedBox.square(
                        dimension: 26,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: UrboColores.borde),
                  ),
                  child: const Icon(Icons.photo_camera_outlined, size: 17, color: UrboColores.negro),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Opcion extends StatelessWidget {
  const _Opcion({required this.icono, required this.texto, required this.valor, this.color = UrboColores.negro});

  final IconData icono;
  final String texto;
  final _OpcionFoto valor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icono, color: color),
      title: Text(
        texto,
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onTap: () => Navigator.of(context).pop(valor),
    );
  }
}
