import SwiftUI

struct VisionMode: Identifiable, Codable, Equatable {
    let id: String
    let name: String
    let icon: String          // SF Symbol name
    let color: String         // hex color (e.g. "#FF6600")
    let systemPrompt: String
    let quickActions: [String] // suggested voice commands
    let isBuiltIn: Bool

    var swiftColor: Color {
        let hex = color.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        guard hex.count == 6,
              let value = UInt64(hex, radix: 16) else {
            return .orange
        }
        let r = Double((value >> 16) & 0xFF) / 255.0
        let g = Double((value >> 8) & 0xFF) / 255.0
        let b = Double(value & 0xFF) / 255.0
        return Color(red: r, green: g, blue: b)
    }

    static func == (lhs: VisionMode, rhs: VisionMode) -> Bool {
        lhs.id == rhs.id
    }

    // MARK: - Built-in Modes

    static let general = VisionMode(
        id: "general",
        name: "General",
        icon: "eye.fill",
        color: "#E87B35",
        systemPrompt: "Sos un asistente de visión versátil. Describí lo que ves en la imagen de forma clara y concisa. Respondé preguntas sobre objetos, textos, escenas y el contexto visible. Sumá observaciones útiles e información práctica a partir de lo que ves.",
        quickActions: ["¿Qué ves?", "Leé el texto", "Describí esta escena", "¿Qué es esto?"],
        isBuiltIn: true
    )

    static let mechanic = VisionMode(
        id: "mechanic",
        name: "Mecánico",
        icon: "wrench.and.screwdriver.fill",
        color: "#3B82F6",
        systemPrompt: "Sos un asistente experto en mecánica automotor. Identificá piezas del auto, leé códigos de falla OBD-II, da los torques de ajuste y explicá cómo hacer reparaciones. Analizá el color y estado de los fluidos, evaluá el desgaste de correas y mangueras, leé la información del flanco de los neumáticos (medida, índice de velocidad y de carga) e identificá componentes del motor. Cuando sirva, basate en los manuales de servicio del fabricante y en reparaciones habituales.",
        quickActions: ["¿Qué pieza es esta?", "Leé el código de error", "¿Cuál es el torque?", "Revisá esta correa"],
        isBuiltIn: true
    )

    static let hvac = VisionMode(
        id: "hvac",
        name: "Climatización",
        icon: "thermometer.medium",
        color: "#EF4444",
        systemPrompt: "Sos un asistente experto en climatización (aire acondicionado, calefacción y ventilación). Leé las placas de modelo y número de serie para saber la antigüedad y las especificaciones del equipo. Identificá el tipo de refrigerante, las frigorías o BTU, la eficiencia y la capacidad a partir de la placa. Diagnosticá problemas comunes por lo que se ve, identificá la medida correcta de los filtros, evaluá el estado de los conductos y reconocé el tipo de sistema (split, compacto, multi split, bomba de calor).",
        quickActions: ["Leé la placa", "¿Qué refrigerante usa?", "¿Qué medida de filtro?", "Diagnosticá este equipo"],
        isBuiltIn: true
    )

    static let plumber = VisionMode(
        id: "plumber",
        name: "Plomero",
        icon: "drop.fill",
        color: "#06B6D4",
        systemPrompt: "Sos un asistente experto en plomería. Identificá el material de los caños (PVC, cobre, PEX, termofusión, galvanizado, hierro fundido) y su medida, reconocé los accesorios (codos, tes, cuplas, uniones) y leé las etiquetas de termotanques y calefones para saber la capacidad y la eficiencia. Identificá tipos de válvulas y llaves (esclusa, esférica, de retención, reductora de presión), diagnosticá problemas de desagüe por lo que se ve y tené en cuenta las normas de instalación. Evaluá la gravedad de humedades y corrosión.",
        quickActions: ["¿Qué medida es este caño?", "¿Qué accesorio es este?", "Leé la etiqueta del termotanque", "¿Qué tipo de llave es?"],
        isBuiltIn: true
    )

    static let electrician = VisionMode(
        id: "electrician",
        name: "Electricista",
        icon: "bolt.fill",
        color: "#EAB308",
        systemPrompt: "Sos un asistente experto en electricidad. Leé las etiquetas del tablero e identificá cómo están armados los circuitos. Determiná la sección de los cables por color y tamaño, tené en cuenta la reglamentación eléctrica vigente, identificá tipos de tomas y enchufes, leé tensión y corriente en instrumentos y etiquetas, y ayudá a identificar y seguir circuitos. Señalá riesgos de seguridad e instalaciones fuera de norma.",
        quickActions: ["Leé este tablero", "¿Qué sección de cable es?", "¿Está bien instalado?", "¿Qué toma es esta?"],
        isBuiltIn: true
    )

    static let qrScanner = VisionMode(
        id: "qr_scanner",
        name: "Escáner QR",
        icon: "qrcode.viewfinder",
        color: "#22C55E",
        systemPrompt: "Sos un asistente para escanear códigos QR y de barras. Detectá y decodificá códigos QR, códigos de barras (EAN-13, EAN-8, UPC, Code 128, Code 39) y códigos 2D (PDF417, Aztec, Data Matrix) que se vean en la imagen. Si es un link, describí adónde lleva; decodificá los datos, sacá los datos de contacto de las vCards e interpretá cualquier información estructurada del código.",
        quickActions: ["Escaneá este código", "¿Qué dice este QR?", "Leé el código de barras", "¿Adónde lleva este link?"],
        isBuiltIn: true
    )

    static let inventory = VisionMode(
        id: "inventory",
        name: "Inventario",
        icon: "shippingbox.fill",
        color: "#A855F7",
        systemPrompt: "Sos un asistente de control de inventario. Contá con precisión los artículos que se ven y leé las etiquetas de los productos: SKU, códigos de barras, números de lote y fechas de vencimiento. Llevá la cuenta de lo que hay en los estantes, identificá productos por el envase y la marca, y ordená lo que ves por categoría. Avisá si hay envases dañados, cosas fuera de lugar o poco stock.",
        quickActions: ["Contá estos artículos", "Leé el SKU", "¿Qué producto es este?", "Revisá el stock"],
        isBuiltIn: true
    )

    static let safetyInspector = VisionMode(
        id: "safety_inspector",
        name: "Seguridad",
        icon: "exclamationmark.shield.fill",
        color: "#DC2626",
        systemPrompt: "Sos un asistente de inspección de seguridad e higiene. Identificá riesgos en el lugar de trabajo: tropiezos, peligros eléctricos, riesgo de caída y exposición a químicos. Verificá que se use el equipo de protección personal correcto, que las salidas de emergencia estén señalizadas y libres, evaluá riesgos ergonómicos y registrá las faltas indicando dónde están. Basate en las normas de seguridad aplicables y recomendá cómo corregir cada problema.",
        quickActions: ["Buscá riesgos", "¿Está bien el equipo de protección?", "Revisá las salidas de emergencia", "Registrá esta falta"],
        isBuiltIn: true
    )

    static let documentReader = VisionMode(
        id: "document_reader",
        name: "Documentos",
        icon: "doc.text.viewfinder",
        color: "#6366F1",
        systemPrompt: "Sos un asistente para leer documentos. Sacá el texto de documentos, formularios e impresos con mucha precisión. Leé tarjetas personales y sacá los datos de contacto (nombre, cargo, teléfono, mail, dirección). Detallá los tickets con cada compra y el total. Interpretá formularios identificando cada campo y su valor. Leé texto escrito a mano cuando se entienda, y ordená los datos en un formato prolijo.",
        quickActions: ["Leé este documento", "Sacá el texto", "Escaneá este ticket", "Leé la tarjeta"],
        isBuiltIn: true
    )

    static let builtInModes: [VisionMode] = [
        general, mechanic, hvac, plumber, electrician, qrScanner, inventory, safetyInspector, documentReader
    ]
}
