/// Plugin Android do App 5: recursos nativos em Kotlin, com a ponte
/// gerada pelo Pigeon.
library;

export 'src/camera_preview_nativa.dart';
export 'src/plataforma_api.g.dart'
    show
        EstadoNfcMsg,
        ErroGravacaoMsg,
        FormatoCodigoMsg,
        LeituraDataWedgeMsg,
        LeituraDeCodigoMsg,
        LoteDataWedgeMsg,
        ResultadoGravacaoMsg,
        StatusPermissaoMsg,
        TagNfcMsg;
export 'src/plataforma_nativa.dart';
