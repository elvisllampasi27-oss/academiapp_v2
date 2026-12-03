import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/enlaces.dart';
import '../../../core/presentation/colores_app.dart';
import '../../../core/presentation/formato_fecha.dart';
import '../domain/compra_play.dart';
import '../domain/configuracion_academia.dart';
import '../domain/cupon.dart';
import '../domain/pago.dart';
import '../domain/repositorio_premium.dart';
import '../../../core/presentation/animaciones.dart';
import '../../../core/presentation/carga_puma.dart';

Future<bool> _abrirExterno(Uri enlace) =>
    launchUrl(enlace, mode: LaunchMode.externalApplication);

/// "987654321" -> enlace de WhatsApp con el mensaje (Perú: +51).
Uri? enlaceWhatsapp(String numero, String mensaje) {
  var digitos = numero.replaceAll(RegExp(r'[^0-9]'), '');
  if (digitos.isEmpty) return null;
  if (digitos.length == 9) digitos = '51$digitos';
  return Uri.parse(
    'https://wa.me/$digitos?text=${Uri.encodeComponent(mensaje)}',
  );
}

/// Por dónde compra Premium este alumno.
///
/// Google Play no deja cobrar contenido digital por fuera de su sistema ni
/// enlazar a otro medio de pago, así que en Android solo existe la compra
/// de Play. El pago con Yape, Plin y cupones queda para la web.
enum CanalCompra { googlePlay, web }

CanalCompra canalActual() => kIsWeb ? CanalCompra.web : CanalCompra.googlePlay;

/// "Hazte Premium": beneficios y la forma de pago de [CanalCompra].
class PremiumPage extends StatefulWidget {
  final String uid;
  final String nombre;
  final String correo;
  final RepositorioPremium repositorio;

  /// Elige la foto del comprobante. null si este dispositivo no puede.
  final Future<Uint8List?> Function()? elegirFoto;
  final Future<bool> Function(Uri enlace) abrirEnlace;
  final DateTime Function() ahora;

  /// null: el de esta plataforma ([canalActual]).
  final CanalCompra? canal;

  /// Compra con Google Play. null: el botón aparece apagado.
  final ServicioCompraPlay? compraPlay;

  const PremiumPage({
    super.key,
    required this.uid,
    required this.nombre,
    required this.correo,
    required this.repositorio,
    this.elegirFoto,
    this.abrirEnlace = _abrirExterno,
    this.ahora = DateTime.now,
    this.canal,
    this.compraPlay,
  });

  @override
  State<PremiumPage> createState() => _PremiumPageState();
}

class _PremiumPageState extends State<PremiumPage> {
  late Future<EstadoPremium> _estado = widget.repositorio.cargar(widget.uid);

  final _operacion = TextEditingController();
  final _codigo = TextEditingController();
  MetodoPago _metodo = MetodoPago.yape;
  Cupon? _cupon;
  String? _avisoCupon;
  Uint8List? _foto;
  bool _enviando = false;
  bool _comprando = false;
  String? _error;

  /// Producto de Google Play con su precio. null: aún no carga o no existe.
  ProductoPlay? _producto;
  bool _productoCargado = false;
  String? _avisoPlay;
  StreamSubscription<void>? _activaciones;

  bool get _enPlay => (widget.canal ?? canalActual()) == CanalCompra.googlePlay;

  @override
  void initState() {
    super.initState();
    final compra = widget.compraPlay;
    if (compra == null || !_enPlay) return;
    // Una compra pendiente que se confirma mientras está aquí.
    _activaciones = compra.activaciones.listen((_) {
      if (mounted) _recargar();
    });
    compra.cargarProducto().then((p) {
      if (mounted) {
        setState(() {
          _producto = p;
          _productoCargado = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _activaciones?.cancel();
    _operacion.dispose();
    _codigo.dispose();
    super.dispose();
  }

  void _recargar() => setState(() {
    _estado = widget.repositorio.cargar(widget.uid);
  });

  Future<void> _aplicarCupon() async {
    final codigo = normalizarCodigo(_codigo.text);
    if (codigo.isEmpty) return;
    final cupon = await widget.repositorio.cupon(codigo, widget.ahora());
    if (!mounted) return;
    setState(() {
      _cupon = cupon;
      _avisoCupon = cupon == null
          ? 'Ese código no existe o ya no está vigente.'
          : null;
    });
  }

  Future<void> _adjuntar() async {
    final foto = await widget.elegirFoto?.call();
    if (foto != null && mounted) setState(() => _foto = foto);
  }

  Future<void> _escribirWhatsapp(
    ConfiguracionAcademia c,
    String detalle,
  ) async {
    final enlace = enlaceWhatsapp(
      c.whatsapp,
      'Hola, soy ${widget.nombre} (${widget.correo}). $detalle',
    );
    if (enlace != null) await widget.abrirEnlace(enlace);
  }

  Future<void> _enviar(ConfiguracionAcademia c, {required bool beca}) async {
    final cupon = _cupon;
    if (!beca && !operacionValida(_operacion.text)) {
      setState(() => _error = 'Escribe el N.º de operación (6 a 20 dígitos).');
      return;
    }
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await widget.repositorio.enviarPago(
        uid: widget.uid,
        nombre: widget.nombre,
        correo: widget.correo,
        metodo: beca ? MetodoPago.beca : _metodo,
        operacion: beca ? '' : normalizarOperacion(_operacion.text),
        monto: cupon?.precioCon(c.precio) ?? c.precio,
        cupon: cupon?.codigo,
        foto: beca ? null : _foto,
      );
      if (!mounted) return;
      _operacion.clear();
      setState(() {
        _foto = null;
        _enviando = false;
      });
      _recargar();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _error = e is StateError
            ? e.message
            : 'No se pudo enviar. Revisa tu conexión.';
      });
    }
  }

  Future<void> _comprarPlay(ServicioCompraPlay compra) async {
    setState(() {
      _comprando = true;
      _error = null;
      _avisoPlay = null;
    });
    try {
      final resultado = await compra.comprar(widget.uid);
      if (!mounted) return;
      setState(() {
        _comprando = false;
        if (resultado == ResultadoCompra.pendiente) {
          _avisoPlay =
              'Tu pago está pendiente en Google Play. Premium se activa '
              'apenas se confirme.';
        }
      });
      if (resultado == ResultadoCompra.activada) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('¡Listo! Ya tienes Premium.')),
        );
      }
    } on ExcepcionCompraPlay catch (e) {
      if (!mounted) return;
      setState(() {
        _comprando = false;
        if (!e.cancelada) _error = e.mensaje;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _comprando = false;
        _error = 'No se pudo completar la compra. Inténtalo de nuevo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Premium')),
      body: FutureBuilder<EstadoPremium>(
        future: _estado,
        builder: (context, s) {
          if (s.hasError) {
            return Center(
              child: OutlinedButton(
                onPressed: _recargar,
                child: const Text('Reintentar'),
              ),
            );
          }
          final estado = s.data;
          if (estado == null) {
            return const Center(child: CargaPuma.compacta());
          }
          final c = estado.configuracion;
          final ahora = widget.ahora();
          final premium = esPremium(estado.premiumHasta, ahora);
          final pendiente = estado.pendiente;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: enCascada([
              _Encabezado(
                premium: premium,
                prueba: estado.enPrueba,
                hasta: estado.premiumHasta,
                precio: _enPlay ? _producto?.precio : 'S/ ${c.precio}',
                dias: c.diasPremium,
              ),
              const SizedBox(height: 16),
              _Beneficios(configuracion: c),
              const SizedBox(height: 16),
              if (_enPlay)
                _compraPlay(c, premium)
              else if (c.pagoEnLinea)
                _compraWeb(c, premium)
              else if (pendiente != null)
                _Pendiente(
                  pago: pendiente,
                  onWhatsapp: c.whatsapp.isEmpty
                      ? null
                      : () => _escribirWhatsapp(
                          c,
                          'Envío el comprobante de mi pago de Premium '
                          '(N.º ${pendiente.operacion}).',
                        ),
                )
              else
                _formulario(c, premium),
              if (!_enPlay && estado.pagos.isNotEmpty) ...[
                const SizedBox(height: 24),
                const Text(
                  'Mis pagos',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                for (final p in estado.pagos) _FilaPago(pago: p),
              ],
            ]),
          );
        },
      ),
    );
  }

  Widget _compraPlay(ConfiguracionAcademia c, bool premium) {
    final compra = widget.compraPlay;
    final precio = _producto?.precio;
    final disponible = compra != null && _producto != null;
    final cargando = compra != null && !_productoCargado;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              premium ? 'Extender Premium' : 'Hazte Premium',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Pago único por ${c.diasPremium} días con Google Play. '
              'No se renueva solo.',
              style: const TextStyle(color: ColoresApp.apagado),
            ),
            if (_avisoPlay case final aviso?)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  aviso,
                  style: const TextStyle(color: ColoresApp.acento),
                ),
              ),
            if (_error case final e?)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  e,
                  style: const TextStyle(color: ColoresApp.naranja),
                ),
              ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: compra == null || !disponible || _comprando
                  ? null
                  : () => _comprarPlay(compra),
              child: _comprando
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      precio == null
                          ? 'Obtener Premium'
                          : 'Obtener Premium · $precio',
                    ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                cargando
                    ? 'Consultando Google Play…'
                    : !disponible
                    ? 'La compra estará disponible pronto.'
                    : 'Los reembolsos siguen la política de Google Play. '
                          'Si eliminas tu cuenta, Premium no se devuelve.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: ColoresApp.apagado, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Web con Culqi: la página /premium/ cobra con Yape o tarjeta y activa
  /// Premium al instante (misma cuenta, misma sesión).
  Widget _compraWeb(ConfiguracionAcademia c, bool premium) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              premium ? 'Extender Premium' : 'Hazte Premium',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Pago único de S/ ${c.precio} por ${c.diasPremium} días con '
              'Yape o tarjeta. No se renueva solo. ¿Tienes un cupón o una '
              'beca? Lo pones al pagar.',
              style: const TextStyle(color: ColoresApp.apagado),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () => widget.abrirEnlace(Uri.parse(enlacePagoWeb)),
              child: const Text('Pagar con Yape o tarjeta'),
            ),
            TextButton(
              onPressed: _recargar,
              child: const Text('Ya pagué: actualizar'),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'Una vez activado no hay reembolso, tampoco si eliminas tu '
                'cuenta.',
                textAlign: TextAlign.center,
                style: TextStyle(color: ColoresApp.apagado, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _formulario(ConfiguracionAcademia c, bool premium) {
    final cupon = _cupon;
    final precio = cupon?.precioCon(c.precio) ?? c.precio;
    final beca = cupon?.tipo == TipoCupon.premiumGratis;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              premium ? 'Extender Premium' : 'Hazte Premium',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _codigo,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Cupón o beca (opcional)',
                    ),
                    onSubmitted: (_) => _aplicarCupon(),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _aplicarCupon,
                  child: const Text('Aplicar'),
                ),
              ],
            ),
            if (_avisoCupon case final aviso?)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  aviso,
                  style: const TextStyle(color: ColoresApp.naranja),
                ),
              ),
            if (cupon != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${cupon.codigo} · ${cupon.beneficio}',
                  style: const TextStyle(color: ColoresApp.celeste),
                ),
              ),
            const SizedBox(height: 18),
            if (beca)
              const Text(
                'Tu beca cubre Premium completo. Envíala y el equipo la '
                'activará.',
              )
            else if (c.yapeNumero.isEmpty)
              const Text(
                'La academia todavía no configuró el pago. Vuelve pronto.',
                style: TextStyle(color: ColoresApp.apagado),
              )
            else ...[
              _Paso(
                numero: 1,
                titulo: 'Paga S/ $precio por Yape o Plin',
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.yapeNumero,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                          if (c.yapeTitular.isNotEmpty)
                            Text(
                              'A nombre de ${c.yapeTitular}',
                              style: const TextStyle(color: ColoresApp.apagado),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copiar número',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: c.yapeNumero));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Número copiado.')),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded),
                    ),
                  ],
                ),
              ),
              _Paso(
                numero: 2,
                titulo: 'Escribe el N.º de operación',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final m in const [
                          MetodoPago.yape,
                          MetodoPago.plin,
                        ])
                          ChoiceChip(
                            label: Text(m.etiqueta),
                            selected: _metodo == m,
                            onSelected: (_) => setState(() => _metodo = m),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _operacion,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      maxLength: 20,
                      decoration: const InputDecoration(
                        labelText: 'N.º de operación',
                        helperText: 'Aparece en la constancia de Yape o Plin.',
                      ),
                    ),
                  ],
                ),
              ),
              _Paso(
                numero: 3,
                titulo: c.fotoComprobante && widget.elegirFoto != null
                    ? 'Adjunta la foto del comprobante'
                    : 'Después, envía la captura por WhatsApp',
                child: c.fotoComprobante && widget.elegirFoto != null
                    ? OutlinedButton.icon(
                        onPressed: _adjuntar,
                        icon: Icon(
                          _foto == null ? Icons.image_outlined : Icons.check,
                        ),
                        label: Text(
                          _foto == null ? 'Elegir foto' : 'Foto adjunta',
                        ),
                      )
                    : const Text(
                        'Al enviar, te aparecerá el botón de WhatsApp para '
                        'mandar la captura. Así se aprueba más rápido.',
                        style: TextStyle(color: ColoresApp.apagado),
                      ),
              ),
            ],
            if (_error case final e?)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  e,
                  style: const TextStyle(color: ColoresApp.naranja),
                ),
              ),
            const SizedBox(height: 14),
            if (beca || c.yapeNumero.isNotEmpty)
              FilledButton(
                onPressed: _enviando ? null : () => _enviar(c, beca: beca),
                child: _enviando
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(beca ? 'Canjear beca' : 'Enviar pago'),
              ),
            if (!beca && c.yapeNumero.isNotEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Premium se activa cuando revisemos tu pago. Una vez '
                  'activado no hay reembolso, tampoco si eliminas tu cuenta.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: ColoresApp.apagado, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Encabezado extends StatelessWidget {
  final bool premium;

  /// Es la prueba gratis: termina el día anterior a [hasta] (el lunes).
  final bool prueba;
  final DateTime? hasta;

  /// Ya con moneda ("S/ 35"). null: todavía no se conoce.
  final String? precio;
  final int dias;

  const _Encabezado({
    required this.premium,
    required this.hasta,
    required this.precio,
    required this.dias,
    this.prueba = false,
  });

  String get _titulo => switch ((premium, prueba)) {
    (true, true) => 'Prueba gratis',
    (true, false) => 'Eres Premium',
    _ => 'Plan gratis',
  };

  String get _detalle {
    final fin = hasta;
    if (!premium || fin == null) {
      final p = precio;
      return p == null
          ? 'Premium por $dias días'
          : 'Premium: $p por $dias días';
    }
    if (prueba) {
      final ultimo = fin.subtract(const Duration(days: 1));
      return 'Todo incluido hasta el ${fechaCorta(ultimo).toLowerCase()}';
    }
    return 'Hasta el ${fechaCorta(fin)} ${fin.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            ColoresApp.acento.withValues(alpha: premium ? 0.30 : 0.16),
            ColoresApp.panel,
          ],
        ),
        border: Border.all(color: ColoresApp.acento.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.workspace_premium,
            color: ColoresApp.acento,
            size: 40,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _titulo,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _detalle,
                  style: const TextStyle(color: ColoresApp.apagado),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Beneficios extends StatelessWidget {
  final ConfiguracionAcademia configuracion;
  const _Beneficios({required this.configuracion});

  @override
  Widget build(BuildContext context) {
    final c = configuracion;
    final lista = [
      (
        Icons.forum_outlined,
        '${c.tutorPremium} dudas al tutor por día',
        'Con el plan gratis: ${c.tutorGratis}',
      ),
      if (c.simulacroSoloPremium)
        (
          Icons.timer_outlined,
          'Examen semanal y ranking',
          'Sábados y domingos, con tu nota por área y tu puesto',
        ),
      (
        Icons.trending_up,
        'Todo lo demás sigue igual',
        'Clases, prácticas y exámenes pasados',
      ),
    ];
    return Card(
      child: Column(
        children: [
          for (final (icono, titulo, detalle) in lista)
            ListTile(
              leading: Icon(icono, color: ColoresApp.acento),
              title: Text(titulo),
              subtitle: Text(detalle),
            ),
        ],
      ),
    );
  }
}

class _Paso extends StatelessWidget {
  final int numero;
  final String titulo;
  final Widget child;

  const _Paso({
    required this.numero,
    required this.titulo,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 13,
            backgroundColor: ColoresApp.acento,
            child: Text(
              '$numero',
              style: const TextStyle(
                color: ColoresApp.fondo,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Pendiente extends StatelessWidget {
  final Pago pago;
  final VoidCallback? onWhatsapp;

  const _Pendiente({required this.pago, required this.onWhatsapp});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.hourglass_top_rounded, color: ColoresApp.acento),
                SizedBox(width: 10),
                Text(
                  'Tu pago está en revisión',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              pago.metodo == MetodoPago.beca
                  ? 'Beca ${pago.cupon}. El equipo la activará pronto.'
                  : 'S/ ${pago.monto} · ${pago.metodo.etiqueta} · '
                        'N.º ${pago.operacion}. Se activa apenas lo confirmemos.',
              style: const TextStyle(color: ColoresApp.apagado),
            ),
            if (onWhatsapp != null && pago.fotoUrl == null) ...[
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: onWhatsapp,
                icon: const Icon(Icons.chat_outlined),
                label: const Text('Enviar captura por WhatsApp'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilaPago extends StatelessWidget {
  final Pago pago;
  const _FilaPago({required this.pago});

  @override
  Widget build(BuildContext context) {
    final (texto, color) = switch (pago.estado) {
      EstadoPago.pendiente => ('En revisión', ColoresApp.acento),
      EstadoPago.aprobado => ('Aprobado', ColoresApp.celeste),
      EstadoPago.rechazado => ('Rechazado', ColoresApp.naranja),
    };
    return Card(
      child: ListTile(
        title: Text(switch (pago.metodo) {
          MetodoPago.beca => 'Beca ${pago.cupon}',
          MetodoPago.googlePlay => 'Google Play',
          _ => 'S/ ${pago.monto} · ${pago.metodo.etiqueta}',
        }),
        subtitle: Text(
          [
            fechaCorta(pago.creadoEn),
            if (pago.estado == EstadoPago.rechazado && pago.motivo != null)
              pago.motivo!,
            if (pago.estado == EstadoPago.aprobado && pago.premiumHasta != null)
              'Premium hasta ${fechaCorta(pago.premiumHasta!)}',
          ].join(' · '),
        ),
        trailing: Text(
          texto,
          style: TextStyle(color: color, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
