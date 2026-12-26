import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/presentation/settings_page.dart';

/// Initial Cusco Quechua glossary; linguistic review remains a release gate.
const quechua = <String, String>{
  'Conecta tu trabajo acad\u00e9mico con nuevas oportunidades.':
      'Yachay llamk\u2019asqaykita musuq atiykunawan tinkuchiy.',
  'PASO 1 DE 2': '1 PURIY, 2 MANTA',
  'T\u00edtulo profesional': 'Profesional sutiyki',
  'Correo privado': 'Pakana correo',
  'Tel\u00e9fono privado': 'Pakana telefono',
  'Tecnolog\u00edas separadas por comas (m\u00e1x. 15)':
      'Tecnologiakunata comawan rakiy (15 kama)',
  'Tecnolog\u00edas separadas por comas': 'Tecnologiakunata comawan rakiy',
  'GitHub (opcional)': 'GitHub (munaspa)',
  'Mostrar correo a empresas': 'Llamk\u2019achiqkunaman correota rikuchiy',
  'Mostrar tel\u00e9fono a empresas':
      'Llamk\u2019achiqkunaman telefonota rikuchiy',
  'Disponible para oportunidades': 'Llamk\u2019aykunapaq kachkani',
  'Enlace HTTPS (opcional)': 'HTTPS tinkina (munaspa)',
  'Enlace al art\u00edculo (opcional)': 'Qillqaman tinkina (munaspa)',
  'Ver GitHub': 'GitHub rikuy',
  'Ver art\u00edculo': 'Qillqata rikuy',
  'Abrir proyecto': 'Llamk\u2019ayta kichay',
  'Editar': 'Allichay',
  'Eliminar': 'Hurquy',
  '\u00bfEliminar este proyecto?': '\u00bfKay llamk\u2019ayta hurquychu?',
  'A\u00fan no hay proyectos': 'Manaraq llamk\u2019aykuna kanchu',
  'A\u00fan no hay un portafolio': 'Manaraq llamk\u2019asqa rikuchiy kanchu',
  'Crear portafolio': 'Llamk\u2019asqa rikuchiyta paqarichiy',
  'Perfil guardado': 'Rikch\u2019ay waqaychasqa',
  'Proyecto guardado': 'Llamk\u2019ay waqaychasqa',
  'Pendiente de sincronizar': 'Tupachinapaq suyaspa',
  'Este estudiante no comparte datos de contacto':
      'Kay yachaq mana rimanakuy willakuyninta rakichinchu',
  'Selecciona un rol': 'Ruwayniykita akllay',
  'Correo no v\u00e1lido': 'Correo mana allinchu',
  'La contrase\u00f1a no cumple los requisitos':
      'Pakana simi mana kamachiykunata hunt\u2019anchu',
  'Entorno sin Firebase configurado': 'Firebase manaraq wakichisqachu',

  'Llank’ay': 'Llank’ay',
  'TU TALENTO, VISIBLE': 'YACHASQAYKI RIKUCHISQA',
  'Bienvenido de nuevo': 'Allin kutimusqayki',
  'Crea tu cuenta': 'Yupayniykita paqarichiy',
  'Nombre completo': 'Hunt’asqa sutiyki',
  'Correo electrónico': 'Correo willakuy',
  'Contraseña': 'Pakana simi',
  'Iniciar sesión': 'Yaykuy',
  'Crear cuenta': 'Yupayta paqarichiy',
  'Estudiante': 'Yachaq',
  'Empresa': 'Llamk’achiq',
  '¿Olvidaste tu contraseña?': '¿Pakana simiykita qunqarqankichu?',
  '¿Aún no tienes cuenta? Crear cuenta': '¿Mana yupayniykichu? Paqarichiy',
  'Ya tengo una cuenta': 'Yupayniyuqña kani',
  'Mi portafolio': 'Llamk’asqaykuna',
  'Perfil': 'Rikch’ay',
  'Editar perfil': 'Rikch’ayta allichay',
  'Guardar': 'Waqaychay',
  'Guardar perfil': 'Rikch’ayta waqaychay',
  'Resumen': 'Pisillapi willakuy',
  'Nivel académico': 'Yachay patay',
  'Pregrado': 'Ñawpaq yachay',
  'Posgrado': 'Qatiq yachay',
  'Tecnologías': 'Tecnologiakuna',
  'Disponible para prácticas': 'Practicapaq kachkani',
  'Sobre mí': 'Ñuqamanta',
  'Proyectos': 'Llamk’aykuna',
  'Añadir': 'Yapay',
  'Nuevo proyecto': 'Musuq llamk’ay',
  'Editar proyecto': 'Llamk’ayta allichay',
  'Título del proyecto': 'Llamk’aypa sutin',
  'Descripción': 'Willakuy',
  'Categoría': 'Raki',
  'Académico': 'Yachaymanta',
  'Personal': 'Kikinpa',
  'Laboral': 'Llamk’aymanta',
  'Investigación': 'Maskhay yachay',
  'Publicar proyecto': 'Llamk’ayta rikuchiy',
  'Tomar foto': 'Fotota hurquy',
  'Elegir de la galería': 'Fotokunamanta akllay',
  'Vista previa': 'Ñawpaq rikuy',
  'Usar foto': 'Fotota churay',
  'Cancelar': 'Ama ruwaychu',
  'Confirmar': 'Arí niy',
  'Contactar': 'Rimanakuy',
  'Guardado': 'Waqaychasqa',
  'Reportar perfil': 'Rikch’aymanta willakuy',
  'Enviar reporte': 'Willakuyta apachiy',
  'Motivo': 'Imarayku',
  'Descubrir talento': 'Yachaqkunata maskhay',
  'Filtros': 'Suysunakuna',
  'Todos': 'Llapan',
  'Disponible ahora': 'Kunan kachkan',
  'Ver resultados': 'Tarisisqakunata rikuy',
  'Limpiar filtros': 'Suysunakunata pichay',
  'Talento destacado': 'Ancha yachaqkuna',
  'Cargar más': 'Aswanta apamuy',
  'Favoritos': 'Munakusqakuna',
  'Aún no guardaste perfiles': 'Manaraq rikch’aykunata waqaycharqankichu',
  'Perfil quitado': 'Rikch’ay hurqusqa',
  'Deshacer': 'Kutichiy',
  'Ajustes': 'Wakichiy',
  'Idioma': 'Rimay',
  'Notificaciones': 'Willakuykuna',
  'Cerrar sesión': 'Lluqsiy',
  'Privacidad y seguridad': 'Pakay hinaspa hark’ay',
  'Modo de apariencia': 'Rikchaynin',
  'Tamaño de texto': 'Qillqap hatun kaynin',
  'Explorar': 'Maskhay',
  'Portafolio': 'Llamk’asqakuna',
  'Reintentar': 'Watiqmanta ruway',
  'No hay contenidos': 'Mana willakuy kanchu',
  'No encontramos perfiles con esos filtros':
      'Kay suysunawan mana rikch’aykunata tarinchischu',
};

class AppText extends ConsumerWidget {
  const AppText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.semanticsLabel,
  });
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final String? semanticsLabel;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(preferencesProvider);
    return ListenableBuilder(
      listenable: prefs,
      builder: (_, _) => Text(
        prefs.language == 'qu' ? (quechua[data] ?? data) : data,
        style: style,
        textAlign: textAlign,
        semanticsLabel: semanticsLabel,
      ),
    );
  }
}

String tr(WidgetRef ref, String text) =>
    ref.read(preferencesProvider).language == 'qu'
    ? (quechua[text] ?? text)
    : text;
