import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'pedido_repository.dart';
import 'vitrina_repository.dart';
import 'venta_vitrina.dart';
import 'nueva_venta_vitrina_page.dart';
import 'theme/app_colors.dart';

class PerfilPage extends StatefulWidget {
  const PerfilPage({super.key});
  @override
  State<PerfilPage> createState() => _PerfilPageState();
}

class _PerfilPageState extends State<PerfilPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _anioSeleccionado = DateTime.now().year;
  int _mesSeleccionado = DateTime.now().month;
  late DateTime _inicioSemanaSeleccionada;
  int? _diaSeleccionado;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    final hoy = DateTime.now();
    _inicioSemanaSeleccionada = DateTime(
      hoy.year,
      hoy.month,
      hoy.day - (hoy.weekday - 1),
    );

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ── RANGOS ───────────────────────────────────
  DateTime get _inicioSemana => _inicioSemanaSeleccionada;
  DateTime get _finSemana => _inicioSemana.add(const Duration(days: 6));

  bool get _esSemanaActual {
    final hoy = DateTime.now();
    final ia = DateTime(hoy.year, hoy.month, hoy.day - (hoy.weekday - 1));
    return _inicioSemana.isAtSameMomentAs(ia);
  }

  DateTime get _inicioMes => DateTime(_anioSeleccionado, _mesSeleccionado, 1);
  DateTime get _finMes => DateTime(_anioSeleccionado, _mesSeleccionado + 1, 0);
  DateTime get _inicioAnio => DateTime(_anioSeleccionado, 1, 1);
  DateTime get _finAnio => DateTime(_anioSeleccionado, 12, 31);

  // ── CÁLCULOS ─────────────────────────────────
  double _ingresosVitrina(DateTime d, DateTime h) =>
      VitrinaRepository.totalEnRango(d, h);

  double _ingresosPedidos(DateTime desde, DateTime hasta) {
    return PedidoRepository.pedidos
        .where(
          (p) =>
              !p.isCancelado &&
              !p.isBorrador &&
              p.isEntregado &&
              p.fechaEntrega.isAfter(
                desde.subtract(const Duration(seconds: 1)),
              ) &&
              p.fechaEntrega.isBefore(hasta.add(const Duration(days: 1))),
        )
        .fold(0.0, (s, p) => s + p.total);
  }

  int _cantidadPedidos(DateTime d, DateTime h) => PedidoRepository.pedidos
      .where(
        (p) =>
            !p.isCancelado &&
            !p.isBorrador &&
            p.isEntregado &&
            p.fechaEntrega.isAfter(d.subtract(const Duration(seconds: 1))) &&
            p.fechaEntrega.isBefore(h.add(const Duration(days: 1))),
      )
      .length;

  int _cantidadVentas(DateTime d, DateTime h) =>
      VitrinaRepository.ventasEnRango(d, h).length;

  double _vitrinaMes(int mes) => _ingresosVitrina(
    DateTime(_anioSeleccionado, mes, 1),
    DateTime(_anioSeleccionado, mes + 1, 0),
  );

  double _pedidosIngresoMes(int mes) => _ingresosPedidos(
    DateTime(_anioSeleccionado, mes, 1),
    DateTime(_anioSeleccionado, mes + 1, 0),
  );

  double get _maxBarAnio {
    double max = 1;
    for (int i = 1; i <= 12; i++) {
      final v = _pedidosIngresoMes(i) + _vitrinaMes(i);
      if (v > max) max = v;
    }
    return max;
  }

  List<int> get _aniosDisponibles {
    final s = {
      ...PedidoRepository.pedidos.map((p) => p.fechaEntrega.year),
      ...VitrinaRepository.ventas.map((v) => v.fecha.year),
      DateTime.now().year,
    }.toList()..sort();
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: AppColors.fondo,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerScrolled) => [
          // ── HEADER con gradiente que cubre status bar ──
          SliverAppBar(
            expandedHeight: 110 + topPadding,
            floating: false,
            pinned: true,
            elevation: 0,
            scrolledUnderElevation: 0,
            shadowColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            backgroundColor: AppColors.vino,
            systemOverlayStyle: const SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: Brightness.light,
            ),
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.pin,
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.vino, AppColors.cereza],
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, topPadding + 10, 16, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Solo texto — sin logo ni botón de ajustes
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Estadísticas',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      // Solo el botón de nueva venta
                      GestureDetector(
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const NuevaVentaVitrinaPage(),
                            ),
                          );
                          setState(() {});
                        },
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.add_shopping_cart,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Tab bar pegado al header
            bottom: TabBar(
              controller: _tabController,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white54,
              indicatorColor: AppColors.seleccionado,
              indicatorWeight: 3,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
              tabs: const [
                Tab(icon: Icon(Icons.view_week, size: 18), text: 'Semana'),
                Tab(icon: Icon(Icons.calendar_month, size: 18), text: 'Mes'),
                Tab(icon: Icon(Icons.calendar_today, size: 18), text: 'Año'),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [_vistaSemana(), _vistaMes(), _vistaAnio()],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════
  // VISTA SEMANA
  // ══════════════════════════════════════════════
  Widget _vistaSemana() {
    final filtroDesde = _diaSeleccionado != null
        ? _inicioSemana.add(Duration(days: _diaSeleccionado!))
        : _inicioSemana;
    final filtroHasta = _diaSeleccionado != null
        ? _inicioSemana.add(Duration(days: _diaSeleccionado!))
        : _finSemana;

    final fVitrina = _ingresosVitrina(filtroDesde, filtroHasta);
    final fPedidos = _ingresosPedidos(filtroDesde, filtroHasta);
    final total = fVitrina + fPedidos;
    final nPedidos = _cantidadPedidos(filtroDesde, filtroHasta);
    final nVentas = _cantidadVentas(filtroDesde, filtroHasta);
    final fDate = DateFormat('dd/MM');

    String tituloRango = _diaSeleccionado != null
        ? DateFormat(
            "EEEE  dd/MM/yyyy",
            'es_ES',
          ).format(filtroDesde).toUpperCase()
        : '${fDate.format(_inicioSemana)} — ${fDate.format(_finSemana)}';

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _selectorSemana(),
          const SizedBox(height: 10),
          // Chip rango
          Row(
            children: [
              Expanded(child: _chipFecha(tituloRango)),
              if (_diaSeleccionado != null) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => setState(() => _diaSeleccionado = null),
                  child: const Text(
                    'Ver semana',
                    style: TextStyle(color: AppColors.vino, fontSize: 12),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          // Tarjetas resumen
          _filaTarjetas(
            _tarjetaStat(
              'Vitrina',
              '\$${fVitrina.toStringAsFixed(0)}',
              Icons.storefront_rounded,
              AppColors.listo,
            ),
            _tarjetaStat(
              'Pedidos',
              '\$${fPedidos.toStringAsFixed(0)}',
              Icons.receipt_long_rounded,
              AppColors.textoPrimario,
            ),
          ),
          const SizedBox(height: 10),
          _filaTarjetas(
            _tarjetaStat(
              'Ventas vitrina',
              '$nVentas',
              Icons.cake_rounded,
              AppColors.textoSecundario,
            ),
            _tarjetaStat(
              'Entregados',
              '$nPedidos',
              Icons.check_circle_rounded,
              AppColors.entregado,
            ),
          ),
          const SizedBox(height: 14),
          _totalCombinado(total),
          const SizedBox(height: 20),
          _seccionTitulo(
            'Toca un día para ver su detalle',
            Icons.bar_chart_rounded,
          ),
          const SizedBox(height: 10),
          _graficaDiasSemana(_inicioSemana),
          const SizedBox(height: 8),
          _leyendaRow(),
          const SizedBox(height: 20),
          _seccionTitulo(
            _diaSeleccionado != null
                ? 'Ventas vitrina del día'
                : 'Ventas vitrina esta semana',
            Icons.list_alt_rounded,
          ),
          const SizedBox(height: 10),
          _listaVentasVitrina(
            VitrinaRepository.ventasEnRango(filtroDesde, filtroHasta),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════
  // VISTA MES
  // ══════════════════════════════════════════════
  Widget _vistaMes() {
    final fVitrina = _ingresosVitrina(_inicioMes, _finMes);
    final fPedidos = _ingresosPedidos(_inicioMes, _finMes);
    final total = fVitrina + fPedidos;
    final nPedidos = _cantidadPedidos(_inicioMes, _finMes);
    final nVentas = _cantidadVentas(_inicioMes, _finMes);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _selectorAnio(),
          const SizedBox(height: 10),
          _selectorMes(),
          const SizedBox(height: 16),
          _filaTarjetas(
            _tarjetaStat(
              'Vitrina',
              '\$${fVitrina.toStringAsFixed(0)}',
              Icons.storefront_rounded,
              AppColors.listo,
            ),
            _tarjetaStat(
              'Pedidos',
              '\$${fPedidos.toStringAsFixed(0)}',
              Icons.receipt_long_rounded,
              AppColors.textoPrimario,
            ),
          ),
          const SizedBox(height: 10),
          _filaTarjetas(
            _tarjetaStat(
              'Días con ventas',
              '$nVentas',
              Icons.cake_rounded,
              AppColors.textoSecundario,
            ),
            _tarjetaStat(
              'Pedidos del mes',
              '$nPedidos',
              Icons.check_circle_rounded,
              AppColors.entregado,
            ),
          ),
          const SizedBox(height: 14),
          _totalCombinado(total),
          const SizedBox(height: 20),
          _seccionTitulo('Ingresos por semana', Icons.bar_chart_rounded),
          const SizedBox(height: 10),
          _graficaSemanasDelMes(),
          const SizedBox(height: 8),
          _leyendaRow(),
          const SizedBox(height: 20),
          _seccionTitulo('Ventas vitrina del mes', Icons.list_alt_rounded),
          const SizedBox(height: 10),
          _listaVentasVitrina(
            VitrinaRepository.ventasEnRango(_inicioMes, _finMes),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════
  // VISTA AÑO
  // ══════════════════════════════════════════════
  Widget _vistaAnio() {
    final fVitrina = _ingresosVitrina(_inicioAnio, _finAnio);
    final fPedidos = _ingresosPedidos(_inicioAnio, _finAnio);
    final total = fVitrina + fPedidos;
    final nPedidos = _cantidadPedidos(_inicioAnio, _finAnio);
    final nVentas = _cantidadVentas(_inicioAnio, _finAnio);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _selectorAnio(),
          const SizedBox(height: 16),
          _filaTarjetas(
            _tarjetaStat(
              'Vitrina',
              '\$${fVitrina.toStringAsFixed(0)}',
              Icons.storefront_rounded,
              AppColors.listo,
            ),
            _tarjetaStat(
              'Pedidos',
              '\$${fPedidos.toStringAsFixed(0)}',
              Icons.receipt_long_rounded,
              AppColors.textoPrimario,
            ),
          ),
          const SizedBox(height: 10),
          _filaTarjetas(
            _tarjetaStat(
              'Ventas vitrina',
              '$nVentas',
              Icons.cake_rounded,
              AppColors.textoSecundario,
            ),
            _tarjetaStat(
              'Pedidos del año',
              '$nPedidos',
              Icons.check_circle_rounded,
              AppColors.entregado,
            ),
          ),
          const SizedBox(height: 14),
          _totalCombinado(total),
          const SizedBox(height: 20),
          _seccionTitulo('Ingresos por mes', Icons.bar_chart_rounded),
          const SizedBox(height: 10),
          _graficaMesesAnio(),
          const SizedBox(height: 8),
          _leyendaRow(),
          const SizedBox(height: 20),
          _seccionTitulo('Detalle mensual', Icons.list_alt_rounded),
          const SizedBox(height: 10),
          _detalleMensualAnio(),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════
  // SELECTOR SEMANA
  // ══════════════════════════════════════════════
  Widget _selectorSemana() {
    final fDate = DateFormat('dd/MM/yyyy');
    String etiqueta;
    if (_esSemanaActual) {
      etiqueta = 'Semana actual';
    } else {
      final hoy = DateTime.now();
      final ia = DateTime(hoy.year, hoy.month, hoy.day - (hoy.weekday - 1));
      final diff = ia.difference(_inicioSemana).inDays ~/ 7;
      etiqueta = diff == 1 ? 'Semana pasada' : 'Hace $diff semanas';
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borde),
        boxShadow: [
          BoxShadow(
            color: AppColors.negro.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(
              Icons.chevron_left,
              color: AppColors.vino,
              size: 28,
            ),
            onPressed: () => setState(() {
              _inicioSemanaSeleccionada = _inicioSemanaSeleccionada.subtract(
                const Duration(days: 7),
              );
              _diaSeleccionado = null;
            }),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${fDate.format(_inicioSemana)} — ${fDate.format(_finSemana)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: AppColors.textoPrimario,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 3),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _esSemanaActual
                        ? AppColors.vino.withValues(alpha: 0.1)
                        : AppColors.seleccionado.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    etiqueta,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: _esSemanaActual
                          ? AppColors.vino
                          : AppColors.textoSecundario,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.chevron_right,
              color: _esSemanaActual ? AppColors.borde : AppColors.vino,
              size: 28,
            ),
            onPressed: _esSemanaActual
                ? null
                : () => setState(() {
                    _inicioSemanaSeleccionada = _inicioSemanaSeleccionada.add(
                      const Duration(days: 7),
                    );
                    _diaSeleccionado = null;
                  }),
          ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════
  // GRÁFICAS
  // ══════════════════════════════════════════════
  Widget _graficaDiasSemana(DateTime inicioSemana) {
    const dias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    double maxY = 1;
    final pedidosDia = List.generate(7, (i) {
      final d = inicioSemana.add(Duration(days: i));
      return _ingresosPedidos(d, d);
    });
    final vitrinaDia = List.generate(7, (i) {
      final d = inicioSemana.add(Duration(days: i));
      return _ingresosVitrina(d, d);
    });
    for (int i = 0; i < 7; i++) {
      final v = pedidosDia[i] + vitrinaDia[i];
      if (v > maxY) maxY = v;
    }

    return _contenedorGrafica(
      height: 190,
      child: BarChart(
        BarChartData(
          maxY: maxY * 1.2,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(
              color: AppColors.borde.withValues(alpha: 0.5),
              strokeWidth: 0.8,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (val, _) {
                  final i = val.toInt();
                  if (i < 0 || i > 6) return const SizedBox();
                  final sel = _diaSeleccionado == i;
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      dias[i],
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                        color: sel
                            ? AppColors.textoPrimario
                            : AppColors.textoSecundario,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(7, (i) {
            final sel = _diaSeleccionado == i;
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: pedidosDia[i] + vitrinaDia[i],
                  width: sel ? 22 : 16,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                  rodStackItems: [
                    BarChartRodStackItem(0, vitrinaDia[i], AppColors.listo),
                    BarChartRodStackItem(
                      vitrinaDia[i],
                      vitrinaDia[i] + pedidosDia[i],
                      AppColors.seleccionado,
                    ),
                  ],
                  color: Colors.transparent,
                  backDrawRodData: BackgroundBarChartRodData(
                    show: sel,
                    toY: maxY * 1.2,
                    color: AppColors.seleccionado.withValues(alpha: 0.15),
                  ),
                ),
              ],
            );
          }),
          barTouchData: BarTouchData(
            touchCallback: (event, response) {
              if (event is FlTapUpEvent && response?.spot != null) {
                final idx = response!.spot!.touchedBarGroupIndex;
                setState(() {
                  _diaSeleccionado = _diaSeleccionado == idx ? null : idx;
                });
              }
            },
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.vino,
              getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                '${dias[group.x]}\n\$${rod.toY.toStringAsFixed(0)}',
                const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _graficaSemanasDelMes() {
    final semanas = <String>[];
    final pedidosSem = <double>[];
    final vitrinaSem = <double>[];
    DateTime cursor = _inicioMes;
    int idx = 1;
    while (cursor.isBefore(_finMes) || cursor.isAtSameMomentAs(_finMes)) {
      final finSem = cursor.add(const Duration(days: 6));
      final hasta = finSem.isAfter(_finMes) ? _finMes : finSem;
      semanas.add('S$idx');
      pedidosSem.add(_ingresosPedidos(cursor, hasta));
      vitrinaSem.add(_ingresosVitrina(cursor, hasta));
      cursor = hasta.add(const Duration(days: 1));
      idx++;
    }
    double maxY = 1;
    for (int i = 0; i < semanas.length; i++) {
      final v = pedidosSem[i] + vitrinaSem[i];
      if (v > maxY) maxY = v;
    }
    return _contenedorGrafica(
      height: 180,
      child: BarChart(
        BarChartData(
          maxY: maxY * 1.2,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(
              color: AppColors.borde.withValues(alpha: 0.5),
              strokeWidth: 0.8,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (val, _) {
                  final i = val.toInt();
                  if (i < 0 || i >= semanas.length) return const SizedBox();
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      semanas[i],
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textoSecundario,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(
            semanas.length,
            (i) => BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: pedidosSem[i] + vitrinaSem[i],
                  width: 28,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                  rodStackItems: [
                    BarChartRodStackItem(0, vitrinaSem[i], AppColors.listo),
                    BarChartRodStackItem(
                      vitrinaSem[i],
                      vitrinaSem[i] + pedidosSem[i],
                      AppColors.seleccionado,
                    ),
                  ],
                  color: Colors.transparent,
                ),
              ],
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.vino,
              getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                '${semanas[group.x]}\n\$${rod.toY.toStringAsFixed(0)}',
                const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _graficaMesesAnio() {
    const meses = ['E', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];
    return _contenedorGrafica(
      height: 200,
      child: BarChart(
        BarChartData(
          maxY: _maxBarAnio * 1.2,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(
              color: AppColors.borde.withValues(alpha: 0.5),
              strokeWidth: 0.8,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (val, _) {
                  final i = val.toInt();
                  if (i < 0 || i > 11) return const SizedBox();
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      meses[i],
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textoSecundario,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(12, (i) {
            final p = _pedidosIngresoMes(i + 1);
            final v = _vitrinaMes(i + 1);
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: p + v,
                  width: 14,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(5),
                  ),
                  rodStackItems: [
                    BarChartRodStackItem(0, v, AppColors.listo),
                    BarChartRodStackItem(v, v + p, AppColors.seleccionado),
                  ],
                  color: Colors.transparent,
                ),
              ],
            );
          }),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.vino,
              getTooltipItem: (group, _, rod, _) {
                const ms = [
                  'Ene',
                  'Feb',
                  'Mar',
                  'Abr',
                  'May',
                  'Jun',
                  'Jul',
                  'Ago',
                  'Sep',
                  'Oct',
                  'Nov',
                  'Dic',
                ];
                return BarTooltipItem(
                  '${ms[group.x]}\n\$${rod.toY.toStringAsFixed(0)}',
                  const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _detalleMensualAnio() {
    const meses = [
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ];
    double maxVal = 1;
    for (int i = 1; i <= 12; i++) {
      final v = _pedidosIngresoMes(i) + _vitrinaMes(i);
      if (v > maxVal) maxVal = v;
    }
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borde),
        boxShadow: [
          BoxShadow(
            color: AppColors.negro.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: List.generate(12, (i) {
          final mes = i + 1;
          final p = _pedidosIngresoMes(mes);
          final v = _vitrinaMes(mes);
          final total = p + v;
          final pct = total / maxVal;
          final esMejor = total > 0 && total == maxVal;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 82,
                      child: Text(
                        meses[i],
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: esMejor
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: esMejor
                              ? AppColors.oroTexto
                              : AppColors.textoSecundario,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: pct,
                          minHeight: 10,
                          backgroundColor: AppColors.fondo,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            esMejor
                                ? AppColors.oro
                                : AppColors.seleccionado,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '\$${total.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: esMejor
                            ? AppColors.oroTexto
                            : AppColors.textoPrimario,
                      ),
                    ),
                  ],
                ),
              ),
              if (i < 11)
                Divider(color: AppColors.borde.withValues(alpha: 0.4), height: 1),
            ],
          );
        }),
      ),
    );
  }

  // ══════════════════════════════════════════════
  // WIDGETS AUXILIARES
  // ══════════════════════════════════════════════
  Widget _selectorAnio() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _aniosDisponibles.map((anio) {
          final sel = anio == _anioSeleccionado;
          return GestureDetector(
            onTap: () => setState(() => _anioSeleccionado = anio),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: sel ? AppColors.vino : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: sel ? AppColors.vino : AppColors.borde,
                ),
                boxShadow: sel
                    ? [
                        BoxShadow(
                          color: AppColors.vino.withValues(alpha: 0.2),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : [],
              ),
              child: Text(
                '$anio',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: sel ? Colors.white : AppColors.textoSecundario,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _selectorMes() {
    const nombres = [
      'Ene',
      'Feb',
      'Mar',
      'Abr',
      'May',
      'Jun',
      'Jul',
      'Ago',
      'Sep',
      'Oct',
      'Nov',
      'Dic',
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(12, (i) {
          final mes = i + 1;
          final sel = mes == _mesSeleccionado;
          return GestureDetector(
            onTap: () => setState(() => _mesSeleccionado = mes),
            child: Container(
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: sel ? AppColors.seleccionado : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: sel ? AppColors.vino : AppColors.borde,
                  width: sel ? 2 : 1,
                ),
              ),
              child: Text(
                nombres[i],
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                  color: sel ? AppColors.textoPrimario : AppColors.textoSecundario,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _seccionTitulo(String titulo, IconData icono) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.seleccionado,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icono, color: AppColors.oroTexto, size: 16),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            titulo,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textoPrimario,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Divider(
            color: AppColors.borde.withValues(alpha: 0.6),
            thickness: 1,
          ),
        ),
      ],
    );
  }

  Widget _filaTarjetas(Widget a, Widget b) => Row(
    children: [
      Expanded(child: a),
      const SizedBox(width: 10),
      Expanded(child: b),
    ],
  );

  Widget _tarjetaStat(
    String titulo,
    String valor,
    IconData icono,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borde),
        boxShadow: [
          BoxShadow(
            color: AppColors.negro.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icono, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textoSecundario,
                  ),
                ),
                Text(
                  valor,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _totalCombinado(double total) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.vino, AppColors.cereza],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.vino.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'INGRESOS TOTALES',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              Text(
                'Vitrina + Pedidos',
                style: TextStyle(color: Colors.white38, fontSize: 10),
              ),
            ],
          ),
          Text(
            '\$${total.toStringAsFixed(2)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _chipFecha(String texto) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
    decoration: BoxDecoration(
      color: AppColors.seleccionado.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.borde),
    ),
    child: Text(
      texto,
      style: const TextStyle(
        fontSize: 11,
        color: AppColors.textoPrimario,
        fontWeight: FontWeight.bold,
      ),
      textAlign: TextAlign.center,
    ),
  );

  Widget _leyendaRow() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      _leyenda(AppColors.listo, 'Vitrina'),
      const SizedBox(width: 16),
      _leyenda(AppColors.seleccionado, 'Pedidos'),
    ],
  );

  Widget _leyenda(Color color, String texto) => Row(
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 5),
      Text(texto, style: const TextStyle(fontSize: 10, color: AppColors.textoSecundario)),
    ],
  );

  Widget _contenedorGrafica({required Widget child, double height = 200}) {
    return Container(
      height: height,
      padding: const EdgeInsets.fromLTRB(4, 12, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borde),
        boxShadow: [
          BoxShadow(
            color: AppColors.negro.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _listaVentasVitrina(List<VentaVitrina> ventas) {
    if (ventas.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borde),
        ),
        child: const Center(
          child: Column(
            children: [
              Icon(
                Icons.storefront_outlined,
                size: 40,
                color: AppColors.borde,
              ),
              SizedBox(height: 8),
              Text(
                'Sin ventas de vitrina registradas',
                style: TextStyle(color: AppColors.textoSecundario, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borde),
        boxShadow: [
          BoxShadow(
            color: AppColors.negro.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: ventas.asMap().entries.map((entry) {
          final i = entry.key;
          final v = entry.value;
          return Column(
            children: [
              ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.listo.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.storefront_rounded,
                    color: AppColors.listo,
                    size: 20,
                  ),
                ),
                title: Text(
                  DateFormat('dd/MM/yyyy').format(v.fecha),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textoPrimario,
                    fontSize: 13,
                  ),
                ),
                subtitle: Text(
                  v.items
                      .map((it) => '${it.cantidad}x ${it.nombre}')
                      .join(', '),
                  style: const TextStyle(fontSize: 11, color: AppColors.textoSecundario),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '\$${v.total.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.listo,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                NuevaVentaVitrinaPage(ventaParaEditar: v),
                          ),
                        );
                        setState(() {});
                      },
                      child: const Icon(
                        Icons.edit_rounded,
                        color: AppColors.textoSecundario,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () {
                        VitrinaRepository.eliminarVenta(v.id);
                        setState(() {});
                      },
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.error,
                        size: 16,
                      ),
                    ),
                  ],
                ),
              ),
              if (i < ventas.length - 1)
                Divider(color: AppColors.borde.withValues(alpha: 0.4), height: 1),
            ],
          );
        }).toList(),
      ),
    );
  }
}
