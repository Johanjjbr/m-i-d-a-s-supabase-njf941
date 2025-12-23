import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/profile_creation_flow/edit_profile_component/edit_profile_component_widget.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'profile_create_model.dart';
export 'profile_create_model.dart';

class ProfileCreateWidget extends StatefulWidget {
  const ProfileCreateWidget({super.key});

  static String routeName = 'profile_Create';
  static String routePath = '/profileCreate';

  @override
  State<ProfileCreateWidget> createState() => _ProfileCreateWidgetState();
}

class _ProfileCreateWidgetState extends State<ProfileCreateWidget> {
  late ProfileCreateModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => ProfileCreateModel());
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: scaffoldKey,
      backgroundColor: FlutterFlowTheme.of(context).secondaryBackground,
      appBar: AppBar(
        backgroundColor: FlutterFlowTheme.of(context).secondaryBackground,
        automaticallyImplyLeading: false,
        actions: [],
        centerTitle: false,
        elevation: 0.0,
      ),
      body: SafeArea(
        top: true,
        child: Align(
          alignment: AlignmentDirectional(0.0, -1.0),
          child: Container(
            width: double.infinity,
            constraints: BoxConstraints(
              maxWidth: 570.0,
            ),
            decoration: BoxDecoration(
              color: FlutterFlowTheme.of(context).secondaryBackground,
            ),
            child: wrapWithModel(
              model: _model.editProfileComponentModel,
              updateCallback: () => safeSetState(() {}),
              child: EditProfileComponentWidget(
                title: 'Crear Perfil',
                confirmButtonText: 'Confirmar',
                navigateAction: () async {
                  context.goNamed(CatalogoWidget.routeName);
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
