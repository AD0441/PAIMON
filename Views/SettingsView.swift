import SwiftUI
import AppKit
import LAICore
struct SettingsView:View {
    @Bindable var model:AppModel
    @State private var googleKey=""
    @State private var showManualMLX=false
    var body:some View {
        VStack(spacing:0) {
        TabView {
            Form {
                Section("Reconocimiento de voz") {
                    Picker("Motor",selection:$model.settings.transcription) { Text("Automático: Apple → Parakeet").tag(TranscriptionBackend.automatic); Text("Apple SpeechTranscriber").tag(TranscriptionBackend.apple); Text("FluidAudio · Parakeet Redux").tag(TranscriptionBackend.fluid) }
                    Picker("Idioma de Apple",selection:$model.settings.locale) { Text("Español").tag("es-ES"); Text("English").tag("en-US") }
                    Text("Parakeet detecta el idioma automáticamente. SpeechTranscriber de macOS 26 usa el idioma seleccionado.").font(.caption).foregroundStyle(.secondary)
                    Text(model.ui(model.speechStatus)).font(.caption).textSelection(.enabled)
                }
                Section("Resumen") {
                    Picker("Plantilla para nuevas sesiones",selection:Binding(get:{model.settings.summaryTemplate ?? .meeting},set:{model.settings.summaryTemplate=$0})) {
                        ForEach(SummaryTemplate.allCases) { template in Text(LocalizedStringKey(template.title)).tag(template) }
                    }
                    Picker("Motor local",selection:$model.settings.summary) { Text("Apple Foundation Models").tag(SummaryBackend.apple); Text("MLX opcional").tag(SummaryBackend.mlx) }
                    Picker("Actualizar cada",selection:$model.settings.summaryInterval) { Text("1 minuto").tag(60.0); Text("3 minutos").tag(180.0); Text("5 minutos").tag(300.0); Text("10 minutos").tag(600.0) }
                    Text("Si se acumula mucho texto, el resumen puede adelantarse después de un minuto. Los silencios no generan inferencias.").font(.caption).foregroundStyle(.secondary)
                    Text(model.ui(model.summaryAvailability)).font(.caption).textSelection(.enabled)
                }
                Button("Comprobar disponibilidad") { Task { await model.checkAvailability() } }
            }.formStyle(.grouped).tabItem { Label("Inteligencia",systemImage:"sparkles") }
            Form {
                Section("Google AI · opcional") {
                    Toggle("Usar Google AI para resumir nuevas sesiones",isOn:Binding(get:{model.settings.googleEnabled==true},set:{ value in Task { await model.setGoogleEnabled(value) } })).toggleStyle(.checkbox).accessibilityIdentifier("enableGoogleAI")
                    Text("Al seleccionarlo se envían fragmentos de transcripción, contexto y resúmenes previos a Google. El reconocimiento de voz y el audio permanecen en el Mac. Requiere Internet y utiliza la cuota de tu proyecto de Google.").font(.caption).foregroundStyle(.secondary)
                    Text("Las sesiones anteriores conservan su motor. Puedes seleccionar Google AI en el panel Resumen de cada sesión.").font(.caption).foregroundStyle(.secondary)
                    Link("Crear o administrar una clave en Google AI Studio",destination:URL(string:"https://aistudio.google.com/apikey")!)
                }
                Section("Credenciales de este Mac") {
                    SecureField(model.ui(model.googleKeySaved ? "Reemplazar clave API":"Clave API de Google AI"),text:$googleKey).accessibilityIdentifier("googleAPIKey")
                    HStack {
                        Button("Guardar en el Llavero") { let value=googleKey; Task { if await model.saveGoogleKey(value) { googleKey="" } } }.disabled(googleKey.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
                        Button("Eliminar clave",role:.destructive) { Task { await model.deleteGoogleKey() } }.disabled(!model.googleKeySaved)
                    }
                    Text(model.ui(model.googleKeySaved ? "Hay una clave guardada en el Llavero. No se incluye en sesiones ni exportaciones.":"Todavía no hay una clave guardada.")).font(.caption).foregroundStyle(.secondary)
                }
                Section("Modelo y conexión") {
                    TextField("Modelo",text:Binding(get:{model.settings.googleModel ?? GoogleAIClient.defaultModel},set:{model.settings.googleModel=$0})).accessibilityIdentifier("googleModel")
                    HStack {
                        Button("Probar conexión") { Task { await model.testGoogleConnection() } }.disabled(model.settings.googleEnabled != true || !model.googleKeySaved || model.googleTesting)
                        if model.googleTesting { ProgressView().controlSize(.small) }
                        Button("Aplicar a la sesión seleccionada") { Task { await model.setSessionGoogle(true) } }.disabled(model.settings.googleEnabled != true || model.selectedSession==nil || model.active || model.summaryWorking)
                    }
                    Text(model.ui(model.googleStatus)).font(.caption).textSelection(.enabled)
                    Text("Probar conexión consulta el modelo sin enviar transcripciones. Actualizar resumen aplica los cambios al contenido de la sesión.").font(.caption).foregroundStyle(.secondary)
                }
            }.formStyle(.grouped).tabItem { Label("Google AI",systemImage:"cloud") }
            Form {
                Section("Dispositivos") {
                    Picker("Micrófono",selection:$model.settings.microphoneDevice) { Text("Predeterminado").tag(UInt32(0)); ForEach(AudioHardware.devices(input:true)) { Text($0.name).tag($0.id) } }
                    Picker("Salida capturada",selection:$model.settings.outputDeviceUID) { Text("Todas las salidas").tag(""); ForEach(AudioHardware.devices(input:false)) { Text($0.name).tag($0.uid) } }
                }
                Section("Audio importado") {
                    Toggle("Normalizar volumen y comprimir picos",isOn:Binding(
                        get:{ model.settings.enhanceImportedAudio==true },
                        set:{ model.settings.enhanceImportedAudio=$0 }
                    )).accessibilityIdentifier("enhanceImportedAudio")
                    Text("Ajusta el nivel antes de transcribir archivos. El audio original se conserva.").font(.caption).foregroundStyle(.secondary)
                }
                Section("Privacidad y almacenamiento") {
                    Toggle("Guardar audio de próximas sesiones",isOn:$model.settings.saveAudio)
                    Text("Desactivado por defecto. El audio opcional se escribe en disco por fuente, con un archivo de sincronización.").font(.caption).foregroundStyle(.secondary)
                    Button("Abrir almacenamiento local") { model.revealStorage() }
                }
                Section("Rendimiento") {
                    Toggle("Reducir trabajo con temperatura elevada",isOn:$model.settings.energySaving)
                    LabeledContent("Presión informada por macOS",value:model.ui(model.memoryPressureLevel.title))
                    Picker("Reanudar tras normalizarse la memoria",selection:Binding(
                        get:{model.settings.memoryRecoverySeconds ?? 15},set:{model.settings.memoryRecoverySeconds=$0})) {
                        Text("5 segundos").tag(5.0)
                        Text("15 segundos · recomendado").tag(15.0)
                        Text("30 segundos").tag(30.0)
                    }
                    Text("El umbral lo fija macOS. PAIMON respeta los avisos y siempre protege ante presión crítica. Este ajuste cambia la espera de recuperación; avisos repetidos la amplían hasta dos minutos.")
                        .font(.caption).foregroundStyle(.secondary)
                    Text("300 fragmentos, 120 hallazgos por página y una generación de resumen a la vez. Los finales pendientes se recuperan cuando baja la presión o al volver a abrir PAIMON.").font(.caption).foregroundStyle(.secondary)
                    Text("Los tiempos, errores y recursos del resumen se registran solo en SQLite local; no incluyen texto ni audio.").font(.caption).foregroundStyle(.secondary)
                }
            }.formStyle(.grouped).disabled(model.active).tabItem { Label("Audio y memoria",systemImage:"waveform") }
            Form {
                Section("Recursos de Apple") {
                    Button("Autorizar descarga del idioma seleccionado") { Task { await model.installSpeech() } }
                    Text("Las descargas requieren autorización. Apple Intelligence se configura desde Ajustes del Sistema. Google AI solo usa red cuando se activa explícitamente.").font(.caption).foregroundStyle(.secondary)
                }
                Section("FluidAudio · Parakeet Redux") {
                    Text("Transcribe audio en varios idiomas en este Mac. Puedes elegirlo como alternativa a Apple Speech.")
                        .font(.caption).foregroundStyle(.secondary)
                    Toggle("Usar Parakeet para transcribir",isOn:Binding(
                        get:{model.settings.transcription == .fluid},
                        set:{model.settings.transcription=$0 ? .fluid:.apple}
                    )).toggleStyle(.checkbox)
                    modelActions(.parakeet,size:"Aproximadamente 220 MB.")
                    DisclosureGroup("Usar modelos propios") {
                        pathRow("FluidWorker",key:\.fluidWorker,folder:false)
                        pathRow("Carpeta Parakeet Redux",key:\.fluidModels,folder:true)
                    }.disabled(model.installingModel != nil)
                }
                Section("Análisis vocal") {
                    Toggle("Mostrar Voz en Sentimientos", isOn: Binding(
                        get: { model.settings.vocalAnalysisEnabled == true },
                        set: { model.settings.vocalAnalysisEnabled = $0 }
                    ))
                    .toggleStyle(.checkbox)
                    .accessibilityIdentifier("enableVocalAnalysis")
                    Text("Mide intensidad, altura y pausas con audio importado o guardado. Los recursos de macOS permiten usarlo sin descargar un modelo adicional.")
                        .font(.caption).foregroundStyle(.secondary)
                    VocalSoundSettings(model: model)
                }
                Section("Emociones de voz · experimental") {
                    Picker("Modelo vocal", selection: Binding(
                        get: { model.settings.vocalEmotionModel ?? .base },
                        set: { model.settings.vocalEmotionModel = $0 }
                    )) {
                        ForEach(VocalEmotionModel.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    .disabled(model.vocalEmotionWorking)
                    Toggle("Activar emociones de voz", isOn: Binding(
                        get: { model.settings.vocalEmotionEnabled == true && model.installedModels.contains((model.settings.vocalEmotionModel ?? .base).package) },
                        set: { enabled in
                            model.settings.vocalEmotionEnabled = enabled
                            if enabled { model.settings.vocalAnalysisEnabled = true }
                        }
                    ))
                    .toggleStyle(.checkbox)
                    .disabled(!model.installedModels.contains((model.settings.vocalEmotionModel ?? .base).package) || model.vocalEmotionWorking)
                    .accessibilityIdentifier("enableVocalEmotion")
                    Text("Solo se carga el modelo elegido. Las etiquetas son estimaciones experimentales, no una evaluación de la persona.")
                        .font(.caption).foregroundStyle(.secondary)
                    ForEach(VocalEmotionModel.allCases, id: \.self) { choice in
                        VStack(alignment: .leading, spacing: 7) {
                            Text(choice.title).fontWeight(.semibold)
                            Text(model.ui(choice.detail)).font(.caption).foregroundStyle(.secondary)
                            Text(ByteCountFormatter.string(fromByteCount: Int64(choice.package.installedBytes), countStyle: .file))
                                .font(.caption).foregroundStyle(.secondary)
                            modelActions(choice.package, size: "El modelo se activa al completar la descarga.")
                            if model.installedModels.contains(choice.package) {
                                Button(model.ui((model.settings.vocalEmotionModel ?? .base) == choice ? "Modelo seleccionado" : "Seleccionar modelo")) {
                                    model.settings.vocalEmotionModel = choice
                                    model.settings.vocalEmotionEnabled = true
                                    model.settings.vocalAnalysisEnabled = true
                                }
                                .disabled(model.vocalEmotionWorking || (model.settings.vocalEmotionModel ?? .base) == choice)
                            }
                        }.padding(.vertical, 5)
                    }
                    Toggle("Explorar similitud vocal con embeddings", isOn: Binding(
                        get: { model.settings.vocalEmbeddingsEnabled == true },
                        set: { model.settings.vocalEmbeddingsEnabled = $0 }
                    ))
                    .disabled((model.settings.vocalEmotionModel ?? .base).embeddingDimension == nil || model.vocalEmotionWorking)
                    Text("Los embeddings describen patrones de voz. Permiten comparar fragmentos y señalar cambios; no son probabilidades de emoción. Esta opción requiere Large o SUPERB ER.")
                        .font(.caption).foregroundStyle(.secondary)
                    HStack {
                        Text("Umbral de cambio expresivo")
                        Slider(value: Binding(
                            get: { model.settings.vocalChangeThreshold ?? 0.2 },
                            set: { model.settings.vocalChangeThreshold = $0 }
                        ), in: 0.05...1, step: 0.05)
                        Text((model.settings.vocalChangeThreshold ?? 0.2).formatted(.number.precision(.fractionLength(2)))).monospacedDigit()
                    }
                    .disabled(model.vocalEmotionWorking)
                }
                Section("Análisis durante la captura") {
                    Toggle("Análisis vocal en vivo", isOn: Binding(get: { model.settings.vocalLiveEnabled == true }, set: {
                        model.settings.vocalLiveEnabled = $0
                        if $0 { model.settings.vocalAnalysisEnabled = true }
                    }))
                    Picker("Intervalo vocal", selection: Binding(get: { model.settings.vocalLiveInterval ?? 30 },
                        set: { model.settings.vocalLiveInterval = $0 })) {
                        Text("Cada 15 segundos").tag(15.0)
                        Text("Cada 30 segundos").tag(30.0)
                        Text("Cada minuto").tag(60.0)
                    }
                    Text("Analiza ventanas de tres segundos sin guardar el audio. Las etiquetas y mediciones sí se conservan. El modelo vocal elegido se usa si está activado; los sonidos se limitan a tu selección.")
                        .font(.caption).foregroundStyle(.secondary)
                    Text("Con presión de memoria, cola ocupada o Parakeet activo se posponen las inferencias vocales. La transcripción tiene prioridad.")
                        .font(.caption).foregroundStyle(.secondary)
                    Toggle("Discurso automático durante la captura", isOn: Binding(
                        get: { model.settings.discourseEnabled == true }, set: { model.settings.discourseEnabled = $0 }))
                    Picker("Intervalo de discurso", selection: Binding(get: { model.settings.discourseInterval ?? 300 },
                        set: { model.settings.discourseInterval = $0 })) {
                        Text("Cada 2 minutos").tag(120.0)
                        Text("Cada 5 minutos").tag(300.0)
                        Text("Cada 10 minutos").tag(600.0)
                    }
                    Text("Temas, argumentos, evolución y recursos del lenguaje se actualizan por bloques. La participación usa la diarización. Los resultados se consolidan al terminar.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Section("Diarización · instalación opcional") {
                    Text("Separa las voces de una sesión para que puedas asignarles nombres.")
                        .font(.caption).foregroundStyle(.secondary)
                    Toggle("Separar voces",isOn:$model.diarizationEnabled).toggleStyle(.checkbox)
                        .accessibilityIdentifier("settingsEnableDiarization")
                    modelActions(.diarization,size:"Aproximadamente 14 MB.")
                    DisclosureGroup("Usar modelos propios") {
                        HStack {
                            TextField("Carpeta de modelos de diarización",text:Binding(
                                get:{model.settings.diarizationModels ?? ""},
                                set:{model.settings.diarizationModels=$0.isEmpty ? nil:$0}
                            ))
                            Button("Elegir…") {
                                if let path=model.choosePath(folder:true) { model.settings.diarizationModels=path }
                            }
                        }
                    }.disabled(model.installingModel != nil)
                }
                Section("MLX · Qwen 1.5B") {
                    Text("Genera resúmenes de la transcripción en este Mac. Es una alternativa a Apple Intelligence y usa la GPU.")
                        .font(.caption).foregroundStyle(.secondary)
                    Toggle("Usar MLX para resumir nuevas sesiones",isOn:Binding(
                        get:{model.settings.summary == .mlx},
                        set:{model.settings.summary=$0 ? .mlx:.apple}
                    )).toggleStyle(.checkbox)
                    modelActions(.mlx,size:"Aproximadamente 1,4 GB instalados con su entorno local.")
                    Button("Instalación manual…") { showManualMLX=true }
                        .buttonStyle(.link)
                        .help("Solo para un entorno MLX que ya instalaste por tu cuenta.")
                        .disabled(model.installingModel != nil)
                }
            }.formStyle(.grouped).disabled(model.active).tabItem { Label("Modelos",systemImage:"shippingbox") }
            Form {
                Section("Idioma de la interfaz") {
                    Picker("Idioma",selection:Binding(get:{model.settings.interfaceLanguage ?? .spanish},set:{model.settings.interfaceLanguage=$0})) {
                        ForEach(AppLanguage.allCases) { language in Text(language.title).tag(language) }
                    }.accessibilityIdentifier("interfaceLanguage")
                    Text("No cambia el idioma de transcripción ni traduce las sesiones guardadas.").font(.caption).foregroundStyle(.secondary)
                }
                Section("Paleta de la aplicación") {
                    Text("Elige un acento. Los fondos y el texto siguen la apariencia clara u oscura de macOS.").font(.callout).foregroundStyle(.secondary)
                    PalettePicker(selection:Binding(get:{model.settings.colorPalette ?? .petroleum},set:{model.settings.colorPalette=$0}))
                    Text("Captura, avisos y errores conservan sus colores de estado.").font(.caption).foregroundStyle(.secondary)
                }
                Section("PAIMON") {
                    HStack(spacing:16) {
                        Image(nsImage:NSApplication.shared.applicationIconImage).resizable().frame(width:64,height:64).accessibilityHidden(true)
                        VStack(alignment:.leading,spacing:5) {
                            Text("Local Audio Intelligence").font(.headline)
                            Text("Transformando sonido en conocimiento.").foregroundStyle(.secondary)
                            Text("Versión \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Desarrollo")").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Text("Creado por Sebastián Pastén F.").textSelection(.enabled)
                    Link(destination:URL(string:"https://ko-fi.com/C0C51WQ1T0")!) {
                        Label("Apoyar el desarrollo en Ko-fi",systemImage:"cup.and.saucer.fill")
                    }.help("Abrir Ko-fi en tu navegador").accessibilityIdentifier("supportKoFi")
                    Text("Tu aporte es voluntario y ayuda a mantener el proyecto.").font(.caption).foregroundStyle(.secondary)
                }
            }.formStyle(.grouped).tabItem { Label("Apariencia",systemImage:"paintpalette") }
        }
        HStack {
            HelpTopicButton(topic:"settings",label:model.ui("Ayuda de ajustes"))
            Text("Ayuda de ajustes").font(.caption).foregroundStyle(.secondary)
            Spacer()
        }.padding(.horizontal,16).padding(.top,4)
        }.padding(12).frame(width:720,height:670)
            .sheet(isPresented:$showManualMLX) { manualMLXSettings }
            .modifier(AppTheme(palette:model.settings.colorPalette ?? .petroleum,language:model.settings.interfaceLanguage ?? .spanish)).onDisappear { googleKey="" }
    }
    private var manualMLXSettings: some View {
        VStack(alignment:.leading,spacing:16) {
            Text("Instalación manual de MLX").font(.headline)
            Text("Usa estos campos si ya preparaste tu propio entorno. Con «Descargar modelos», PAIMON configura todo automáticamente.")
                .foregroundStyle(.secondary)
            Form {
                pathRow("Python de MLX",key:\.mlxPython,folder:false)
                pathRow("Script de integración",key:\.mlxScript,folder:false)
                pathRow("Carpeta del modelo",key:\.mlxModel,folder:true)
            }.formStyle(.grouped).disabled(model.active || model.installingModel != nil)
            HStack {
                Spacer()
                Button("Listo") { showManualMLX=false }.keyboardShortcut(.defaultAction)
            }
        }.padding(24).frame(width:550,height:310)
    }

    @ViewBuilder private func modelActions(_ package:OptionalModelPackage,size:LocalizedStringKey) -> some View {
        if model.installingModel==package {
            ProgressView(value:model.modelDownloadProgress) {
                if package == .mlx && model.modelDownloadProgress>=0.94 {
                    Text("Preparando MLX…")
                } else { Text("Descargando modelos…") }
            }
            Button("Cancelar descarga") { model.cancelModelDownload() }
        } else if model.installedModels.contains(package) {
            Label("Modelos instalados · disponibles sin Internet",systemImage:"checkmark.circle")
            Button("Borrar modelos",role:.destructive) { model.removeModel(package) }
                .disabled(model.installingModel != nil || model.summaryWorking || (package.isVocalEmotion && model.vocalEmotionWorking))
                .accessibilityIdentifier("removeModel-\(package.rawValue)")
        } else {
            Button("Descargar modelos") { model.downloadModel(package) }
                .disabled(model.installingModel != nil)
                .accessibilityIdentifier("downloadModel-\(package.rawValue)")
            Text(size).font(.caption).foregroundStyle(.secondary)
        }
        if let error=model.modelErrors[package] {
            Text(error).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
        }
    }
    private func pathRow(_ title:String,key:WritableKeyPath<AppSettings,String>,folder:Bool) -> some View {
        HStack { TextField(LocalizedStringKey(title),text:Binding(get:{model.settings[keyPath:key]},set:{model.settings[keyPath:key]=$0})); Button("Elegir…") { model.choosePath(key,folder:folder) } }
    }
}

struct AppTheme:ViewModifier {
    var palette:AppPalette
    var language:AppLanguage = .spanish
    @Environment(\.colorScheme) private var scheme
    func body(content:Content) -> some View { content.tint(palette.tint(for:scheme)).environment(\.locale,language.locale) }
}
extension AppModel {
    /// Dynamic UI strings require explicit lookup; session content is never passed here.
    func ui(_ key:String) -> String {
        guard settings.interfaceLanguage == .english,
              let path=Bundle.main.path(forResource:"en",ofType:"lproj"),let bundle=Bundle(path:path) else { return key }
        let translated=bundle.localizedString(forKey:key,value:key,table:nil)
        if translated != key { return translated }
        for prefix in ["Resumen pendiente: ","Síntesis pendiente: ","Generando resumen · ","Resumen actualizado · "] where key.hasPrefix(prefix) {
            return bundle.localizedString(forKey:prefix,value:prefix,table:nil)+key.dropFirst(prefix.count)
        }
        return key
    }
}
extension AppPalette {
    func tint(for scheme:ColorScheme) -> Color {
        let light:(Double,Double,Double),dark:(Double,Double,Double)
        switch self {
        case .petroleum: light=(0.13,0.36,0.45); dark=(0.40,0.72,0.82)
        case .sage: light=(0.26,0.40,0.30); dark=(0.62,0.77,0.62)
        case .copper: light=(0.60,0.29,0.17); dark=(0.91,0.64,0.46)
        case .graphite: light=(0.31,0.35,0.40); dark=(0.73,0.77,0.83)
        }
        let value=scheme == .dark ? dark:light
        return Color(red:value.0,green:value.1,blue:value.2)
    }
}
private struct PalettePicker:View {
    @Binding var selection:AppPalette
    @Environment(\.colorScheme) private var scheme
    var body:some View {
        HStack(spacing:10) {
            ForEach(AppPalette.allCases) { palette in
                Button { selection=palette } label: {
                    VStack(spacing:10) {
                        HStack(spacing:5) {
                            Circle().fill(palette.tint(for:scheme)).frame(width:25,height:25)
                            Circle().fill(palette.tint(for:scheme).opacity(0.35)).frame(width:16,height:16)
                        }.frame(height:30)
                        Text(LocalizedStringKey(palette.title)).font(.callout.weight(.medium))
                        Image(systemName:selection==palette ? "checkmark.circle.fill":"circle").foregroundStyle(selection==palette ? palette.tint(for:scheme):Color.secondary)
                    }.frame(maxWidth:.infinity).padding(.vertical,14)
                        .background(palette.tint(for:scheme).opacity(selection==palette ? 0.10:0.03),in:RoundedRectangle(cornerRadius:10))
                        .overlay { RoundedRectangle(cornerRadius:10).strokeBorder(selection==palette ? palette.tint(for:scheme):Color.secondary.opacity(0.2),lineWidth:selection==palette ? 2:1) }
                        .contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityLabel("Paleta \(palette.title)")
                    .accessibilityAddTraits(selection==palette ? .isSelected:[])
                    .accessibilityIdentifier("palette-\(palette.rawValue)")
            }
        }.padding(.vertical,6)
    }
}


private struct VocalSoundSettings: View {
    var model: AppModel
    @State private var expanded = false
    @State private var categories: [String] = []
    @State private var query = ""
    @State private var failed = false

    var body: some View {
        DisclosureGroup("Sonidos por detectar", isExpanded: $expanded) {
            Text("\(model.vocalSoundIdentifiers.count) categorías seleccionadas")
                .font(.caption).foregroundStyle(.secondary)
            if failed {
                Text("No se pudo leer el catálogo de sonidos de Apple.")
                    .font(.caption).foregroundStyle(.secondary)
            } else if categories.isEmpty {
                ProgressView().controlSize(.small)
            } else {
                TextField("Buscar sonidos", text: $query)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("findSoundCategory")
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 7) {
                        ForEach(filtered, id: \.self) { identifier in
                            Toggle(model.ui(VocalSoundAnalysis.categoryName(identifier)), isOn: selection(for: identifier))
                                .toggleStyle(.checkbox)
                                .accessibilityIdentifier("soundCategory-\(identifier)")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(height: 190)
                HStack {
                    Button("Restaurar risas y aplausos") { model.vocalSoundIdentifiers = VocalSoundAnalysis.defaultIdentifiers }
                    Button("Quitar selección") { model.vocalSoundIdentifiers = [] }
                        .disabled(model.vocalSoundIdentifiers.isEmpty)
                }
                .controlSize(.small)
            }
        }
        .accessibilityIdentifier("vocalSoundPreferences")
        .task(id: expanded) {
            guard expanded, categories.isEmpty else { return }
            failed = false
            do {
                let available = try await VocalSoundAnalysis.availableIdentifiers()
                try Task.checkCancellation()
                let defaults = VocalSoundAnalysis.defaultIdentifiers
                categories = available.sorted { (defaults.contains($0) ? 0 : 1, $0) < (defaults.contains($1) ? 0 : 1, $1) }
            } catch is CancellationError {
            } catch {
                failed = true
            }
        }
    }

    private var filtered: [String] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return categories }
        return categories.filter {
            model.ui(VocalSoundAnalysis.categoryName($0)).localizedStandardContains(term) ||
                $0.replacingOccurrences(of: "_", with: " ").localizedStandardContains(term)
        }
    }

    private func selection(for identifier: String) -> Binding<Bool> {
        Binding(get: { model.vocalSoundIdentifiers.contains(identifier) }, set: { enabled in
            var selected = model.vocalSoundIdentifiers
            if enabled { selected.insert(identifier) } else { selected.remove(identifier) }
            model.vocalSoundIdentifiers = selected
        })
    }
}
