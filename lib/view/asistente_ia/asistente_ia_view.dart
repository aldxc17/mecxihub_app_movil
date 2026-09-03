import 'package:flutter/material.dart';
import 'package:mecxihub_app_movil/widgets/custom_bottom_bar.dart';
import 'package:mecxihub_app_movil/widgets/custom_drawer.dart';
import 'package:mecxihub_app_movil/widgets/custom_header.dart';

class AsistenteIAView extends StatelessWidget {
  const AsistenteIAView({super.key});

  @override
  Widget build(BuildContext context) {
    final Color bgLight = const Color(0xFFF4F7FA);
    final Color accentBlue = const Color(0xFF0066FF);

    return Scaffold(
      backgroundColor: bgLight,
      drawer: const CustomDrawer(),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const CustomHeader(),
            // --- CUERPO PRINCIPAL BLANCO REDONDEADO ---
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: bgLight,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                  child: Column(
                    children: [
                      // Contenido deslizable del reporte/chat
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                               Row(
                                children: [
                                  Expanded(
                                    child: SingleChildScrollView(
                                      padding: const EdgeInsets.symmetric(horizontal: 20),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: const [
                                                Text(
                                                  'Asistente IA ✨',
                                                  style: TextStyle(color: Colors.black, fontSize: 24, fontWeight: FontWeight.bold),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                SizedBox(height: 2),
                                                Text(
                                                  'Tu experto mecánico inteligente',
                                                  style: TextStyle(color: Color.fromARGB(179, 90, 88, 88), fontSize: 15),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ),
                                          ),
                                          // Avatar Animado del Robot 
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(20),
                                            child: SizedBox(
                                              width: 75,
                                              height: 60,
                                              child: Image.asset('assets/images/ai_bot.png', fit: BoxFit.contain),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              // BURBUJA DE MENSAJE DEL USUARIO
                              Align(
                                alignment: Alignment.centerRight,
                                child: Container(
                                  width: MediaQuery.of(context).size.width * 0.82,
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 4)],
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const CircleAvatar(
                                        radius: 14,
                                        backgroundColor: Colors.blue,
                                        child: Icon(Icons.person, size: 16, color: Colors.white),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: const [
                                            Text(
                                              'El cliente comenta que el auto vibra al frenar a altas velocidades y escuchan un chirrido.',
                                              style: TextStyle(fontSize: 15, color: Colors.black87),
                                            ),
                                            SizedBox(height: 4),
                                            Align(
                                              alignment: Alignment.bottomRight,
                                              child: Text('9:30 AM', style: TextStyle(fontSize: 13, color: Colors.grey)),
                                            )
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // COMPONENTE: ANÁLISIS DEL ASISTENTE
                              _buildAnalysisCard(),
                              const SizedBox(height: 12),

                              // FILA DE REFACCIONES E INFORMACIÓN ADICIONAL
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Izquierda: Refacciones recomendadas
                                  Expanded(child: _buildRefaccionesCard()),
                                  const SizedBox(width: 10),
                                  // Derecha: Info técnica adicional
                                  Expanded(child: _buildInfoAdicionalCard()),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // COMPONENTE: CHECKLIST SUGERIDO
                              _buildChecklistCard(),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                      ),

                      // --- ENTRADA DE TEXTO Y ACCIONES DE CHAT ---
                      _buildChatInputArea(accentBlue),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const CustomBottomBar(currentIndex: 4), 
    );
  }

  // --- COMPONENTES INTERNOS ---

  Widget _buildAnalysisCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 4)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.auto_awesome_outlined, color: Colors.purple, size: 18),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Análisis del asistente IA',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF002244)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Con base en los síntomas proporcionados, estas son las posibles causas más probables:',
            style: TextStyle(fontSize: 14, color: Colors.black54),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 6,
                child: Column(
                  children: [
                    _buildProbabilidadItem('1', 'Disco de freno desgastado', 'Alta', Colors.green),
                    _buildProbabilidadItem('2', 'Balatas de freno desgastadas', 'Alta', Colors.green),
                    _buildProbabilidadItem('3', 'Suciedad en las pastillas', 'Media', Colors.orange),
                    _buildProbabilidadItem('4', 'Baleros de rueda dañados', 'Baja', Colors.grey),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Simulación visual del disco de freno en 3D del mock
              Expanded(
                flex: 4,
                child: Container(
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.album_outlined, size: 65, color: Colors.blueGrey),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildProbabilidadItem(String num, String causa, String nivel, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          CircleAvatar(
            radius: 10,
            backgroundColor: const Color(0xFF002244).withValues(alpha: 0.1),
            child: Text(num, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF002244))),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              causa,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(' $nivel', style: TextStyle(fontSize: 13, color: color, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildRefaccionesCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      height: 230,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.shopping_cart_outlined, color: Colors.green, size: 18),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Refacciones',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF002244)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildRefaccionItem('Balatas del.', r'$850 MXN'),
                _buildRefaccionItem('Discos freno', r'$1,350 MXN'),
                _buildRefaccionItem('Kit montaje', r'$220 MXN'),
              ],
            ),
          ),
          const Divider(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text('Ver más opciones', style: TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.bold)),
              Icon(Icons.chevron_right, size: 16, color: Colors.grey),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildRefaccionItem(String title, String price) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(6)),
          child: const Icon(Icons.layers_outlined, size: 20, color: Colors.grey),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87), maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(price, style: const TextStyle(fontSize: 13, color: Colors.green, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoAdicionalCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      height: 230,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: const [
              Icon(Icons.info_outline, color: Colors.blue, size: 18),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Información',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF002244)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          _buildInfoRow(Icons.report_problem_outlined, 'Urgencia', 'Media', isBadge: true),
          _buildInfoRow(Icons.access_time, 'Tiempo est.', '1.5 - 2.0 hrs', colorValue: Colors.blue),
          _buildInfoRow(Icons.gavel_outlined, 'Mano obra', r'$1,000 MXN'),
          _buildInfoRow(Icons.hd, 'Alineación', 'Sí', colorValue: Colors.green),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, {Color? colorValue, bool isBadge = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: Colors.grey),
            const SizedBox(width: 4),
            Expanded(
              child: Text(label, style: const TextStyle(fontSize: 13, color: Colors.black54), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        const SizedBox(height: 1),
        isBadge
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(4)),
                child: Text(value, style: const TextStyle(color: Colors.orange, fontSize: 13, fontWeight: FontWeight.bold)),
              )
            : Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: colorValue ?? const Color(0xFF002244))),
      ],
    );
  }

  Widget _buildChecklistCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Expanded(
                child: Text(
                  'Checklist sugerido',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF002244)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(width: 8),
              Text('0 / 6 completados', style: TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 6,
                child: Column(
                  children: [
                    _buildChecklistItem('Inspeccionar espesor discos'),
                    _buildChecklistItem('Revisar estado de balatas'),
                    _buildChecklistItem('Verificar alineación rines'),
                    _buildChecklistItem('Inspeccionar baleros rueda'),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 4,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0xFFE8F0FE), borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.assignment_turned_in_outlined, color: Colors.blue, size: 24),
                      SizedBox(height: 4),
                      Text('Sigue estos pasos para un diagnóstico seguro.', style: TextStyle(fontSize: 12, color: Colors.black87), textAlign: TextAlign.center),
                    ],
                  ),
                ),
              )
            ],
          )
        ],
      ),
    );
  }

  Widget _buildChecklistItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(Icons.check_box_outline_blank, size: 18, color: Colors.grey.shade400),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14, color: Colors.black87), maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }

  Widget _buildChatInputArea(Color accentBlue) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      color: Colors.white,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Barra de escritura e íconos de adjunto/micrófono
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F7FA),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    children: const [
                      Expanded(
                        child: TextField(
                          style: TextStyle(fontSize: 15),
                          decoration: InputDecoration(
                            hintText: 'Escribe tu mensaje...',
                            hintStyle: TextStyle(color: Colors.grey, fontSize: 15),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      Icon(Icons.attach_file, color: Colors.grey, size: 22),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              CircleAvatar(
                radius: 24,
                backgroundColor: accentBlue,
                child: const Icon(Icons.mic, color: Colors.white, size: 22),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Botones inferiores de utilidades rápidas de IA
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildUtilityButton(Icons.chat_bubble_outline, 'Diagnóstico', 'Consulta', Colors.blue),
              _buildUtilityButton(Icons.keyboard_voice_outlined, 'Dictado', 'Voz', Colors.purple),
              _buildUtilityButton(Icons.camera_alt_outlined, 'Imagen', 'Foto', Colors.orange),
              _buildUtilityButton(Icons.description_outlined, 'Reporte', 'Resumen', Colors.green),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildUtilityButton(IconData icon, String title, String subtitle, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFF4F7FA),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF002244)), maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.grey), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}