// lib/control_tandas.dart (VERSIÓN CON REDISEÑO MODERNO)
import 'package:flutter/material.dart';
import 'package:postres_app/crear_tanda_page.dart';
import 'package:postres_app/database.dart';
import 'package:postres_app/informe_ingresos.dart';
import 'package:postres_app/tanda.dart';
import 'package:postres_app/tema/app_theme.dart';
import 'package:postres_app/ver_pedidos_desde_bd.dart';
import 'util/app_colors.dart';
import 'package:postres_app/widgets/acrylic_card.dart';

class ControlTandasPage extends StatefulWidget {
  const ControlTandasPage({super.key});

  @override
  State<ControlTandasPage> createState() => _ControlTandasPageState();
}

class _ControlTandasPageState extends State<ControlTandasPage> {
  // Las listas separadas se mantienen
  List<Map<String, dynamic>> tandasActivas = [];
  List<Map<String, dynamic>> tandasAgotadas = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    cargar();
  }

  Future<void> cargar() async {
    if (!mounted) return;
    setState(() => isLoading = true);
    
    final data = await AppDatabase.obtenerTandasConMetricas();
    
    final List<Map<String, dynamic>> activas = [];
    final List<Map<String, dynamic>> agotadas = [];

    for (var tanda in data) {
      final stock = tanda['stockTotal'] as int;
      if (stock > 0) {
        activas.add(tanda);
      } else {
        agotadas.add(tanda);
      }
    }

    if (!mounted) return;
    setState(() {
      tandasActivas = activas;
      tandasAgotadas = agotadas;
      isLoading = false;
    });
  }

  Future<void> crearOEditarTanda({Map<String, dynamic>? tandaData}) async {
    final Tanda? tandaExistente = tandaData != null 
      ? Tanda(id: tandaData['id'], nombre: tandaData['nombre'])
      : null;

    final guardado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CrearTandaPage(tandaExistente: tandaExistente),
      ),
    );

    if (guardado == true) {
      await cargar();
    }
  }

  Future<void> eliminar(Map<String, dynamic> tandaData) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: kColorBackground1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Eliminar Tanda', style: TextStyle(color: kColorPrimary)),
        content: Text('¿Seguro que deseas eliminar "${tandaData['nombre']}"? Se borrarán todos sus pedidos y gastos asociados.', style: const TextStyle(color: kColorTextDark)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('Cancelar', style: TextStyle(color: kColorTextDark.withOpacity(0.7)))),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            child: const Text('Sí, Eliminar'),
          ),
        ],
      ),
    );

    if (ok == true && tandaData['id'] != null) {
      await AppDatabase.eliminarTanda(tandaData['id']!);
      await cargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        floatingActionButton: FloatingActionButton(
          onPressed: () => crearOEditarTanda(),
          backgroundColor: kColorPrimary,
          foregroundColor: Colors.white,
          child: const Icon(Icons.add),
        ),
        body: Container(
          decoration: const BoxDecoration(gradient: LinearGradient(colors: [kColorBackground1, kColorBackground2], begin: Alignment.topLeft, end: Alignment.bottomRight)),
          
          child: Column(
            children: [
              // --- ✨ CAMBIO DE DISEÑO: HEADER MODERNO ---
              // Eliminamos el 'HeaderClipper' y usamos un 'Container'
              // con bordes redondeados, como en 'inventario_page.dart'.
              Container(
                padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [kColorHeader1, kColorHeader2],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    )
                  ],
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      child: Row(
                        children: [
                          const SizedBox(width: 48), // Espacio para centrar
                          const Expanded(
                            child: Text(
                              'Tandas y Pedidos',
                              style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.refresh, color: Colors.white),
                            onPressed: cargar,
                          ),
                        ],
                      ),
                    ),
                    // Las Pestañas se mantienen
                    const TabBar(
                      indicatorColor: Colors.white,
                      indicatorWeight: 3,
                      labelColor: Colors.white,
                      unselectedLabelColor: Colors.white70,
                      tabs: [
                        Tab(icon: Icon(Icons.inventory_2_outlined), text: 'Activas'),
                        Tab(icon: Icon(Icons.archive_outlined), text: 'Agotadas'),
                      ],
                    )
                  ],
                ),
              ),
              // --- FIN DEL HEADER MODERNO ---

              // El resto de la lógica de pestañas es la misma
              Expanded(
                child: isLoading
                    ? const Center(child: CircularProgressIndicator(color: kColorPrimary))
                    : TabBarView(
                        children: [
                          _buildTandaList(tandasActivas, "Activas"),
                          _buildTandaList(tandasAgotadas, "Agotadas"),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget para construir la lista (reutilizable para ambas pestañas)
  Widget _buildTandaList(List<Map<String, dynamic>> lista, String tabName) {
    if (lista.isEmpty) {
      return _buildEmptyState(tabName);
    }
    
    return RefreshIndicator(
      onRefresh: cargar,
      color: kColorPrimary,
      child: ListView.builder(
        // Añadimos más espacio arriba para que "respire"
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        itemCount: lista.length,
        itemBuilder: (context, i) {
          final t = lista[i];
          return _buildTandaCard(t); // Usamos la nueva tarjeta desplegable
        },
      ),
    );
  }

  Widget _buildEmptyState(String tabName) {
     return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(tabName == "Activas" ? Icons.inventory_2_outlined : Icons.archive_outlined, size: 80, color: kColorPrimary.withOpacity(0.4)),
          const SizedBox(height: 16),
          Text('No hay tandas ${tabName.toLowerCase()}', style: const TextStyle(fontSize: 24, color: kColorTextDark)),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40.0),
            child: Text(
              tabName == "Activas" 
                ? 'Crea una nueva tanda con stock tocando el botón "+".'
                : 'Aquí aparecerán las tandas cuando su stock se agote.',
              textAlign: TextAlign.center,
              style: TextStyle(color: kColorTextDark.withOpacity(0.7), fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  // --- ✨ CAMBIO DE DISEÑO: TARJETA DE TANDA MODERNA ---
  Widget _buildTandaCard(Map<String, dynamic> t) {
    final count = t['pedidosCount'] as int;
    final stock = t['stockTotal'] as int;
    final int tandaId = t['id'];
    final String nombreTanda = t['nombre'];
    final bool estaActiva = stock > 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0), // Damos espacio entre tarjetas
      child: AcrylicCard(
        child: ExpansionTile(
          // El título es la tarjeta que tenías antes
          title: Row(
            children: [
              // --- ✨ Icono Cuadrado Moderno ---
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  // El color del fondo cambia si está activa o no
                  color: estaActiva ? kColorPrimary.withOpacity(0.1) : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.collections_bookmark_outlined,
                  size: 28,
                  // El color del icono también cambia
                  color: estaActiva ? kColorPrimary : Colors.grey.shade600,
                ),
              ),
              // --- Fin del Icono Moderno ---
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nombreTanda, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kColorTextDark)),
                    const SizedBox(height: 4),
                    // Mostramos el stock y los pedidos
                    Text(
                      'Stock: $stock uds • $count pedidos',
                      style: TextStyle(fontSize: 14, color: kColorTextDark.withOpacity(0.6)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Los botones de editar/borrar van al final
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit_outlined, color: kColorTextDark, size: 22),
                tooltip: 'Editar nombre',
                onPressed: () => crearOEditarTanda(tandaData: t)
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 22),
                tooltip: 'Eliminar tanda',
                onPressed: () => eliminar(t)
              ),
            ],
          ),
          // Los hijos son las opciones que se expanden
          children: [
            const Divider(height: 1, indent: 16, endIndent: 16),
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined, color: kColorPrimary),
              title: const Text('Control de Pedidos', style: TextStyle(color: kColorTextDark)),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => VerPedidosDesdeBDPage(
                        tandaId: tandaId, nombreTanda: nombreTanda),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.bar_chart_outlined, color: kColorPrimary),
              title: const Text('Informe de Ingresos', style: TextStyle(color: kColorTextDark)),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => InformeIngresosPage(
                        tandaId: tandaId, nombreTanda: nombreTanda),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// --- CLASE ELIMINADA ---
// Ya no necesitamos el 'HeaderClipper', lo borramos.