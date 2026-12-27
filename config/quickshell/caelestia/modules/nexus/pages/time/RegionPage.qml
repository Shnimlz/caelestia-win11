import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    // Temperature units (there must be one for each value of the TemperatureUnit enum)
    readonly property list<MenuItem> tempItems: [
        MenuItem {
            text: Es.tr("Auto")
            value: TemperatureUnit.Auto
        },
        MenuItem {
            text: Es.tr("°C")
            value: TemperatureUnit.Celsius
        },
        MenuItem {
            text: Es.tr("°F")
            value: TemperatureUnit.Fahrenheit
        },
        MenuItem {
            text: Es.tr("K")
            value: TemperatureUnit.Kelvin
        }
    ]

    // Data size units (there must be one for each value of the DataUnit enum)
    readonly property list<MenuItem> dataItems: [
        MenuItem {
            text: Es.tr("Binary (KiB, MiB)")
            value: DataUnit.Binary
        },
        MenuItem {
            text: Es.tr("Decimal (KB, MB)")
            value: DataUnit.Decimal
        }
    ]

    // Clock formats (there must be one for each value of the ClockFormat enum)
    readonly property list<MenuItem> clockItems: [
        MenuItem {
            text: Es.tr("Auto")
            value: ClockFormat.Auto
        },
        MenuItem {
            text: Es.tr("12-hour")
            value: ClockFormat.TwelveHour
        },
        MenuItem {
            text: Es.tr("24-hour")
            value: ClockFormat.TwentyFourHour
        }
    ]

    title: Es.tr("Language & region")

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: 4

        // Language
        SectionHeader {
            first: true
            text: Es.tr("Language")
        }

        SelectRow {
            first: true
            last: true
            label: Es.tr("UI language")
            icon: "language"
            subtext: Es.supportedLanguages.length > 0 ? Es.tr("The language used in the shell UI") : "El shell aún no trae traducciones. Esta ventana y el menú Inicio están en español."
            active: menuItems.find(i => i.modelData === Es.language) ?? autoLang
            onSelected: item => {
                Es.language = item.modelData ?? ""; // qmllint disable missing-property
            }

            menuItems: [autoLang, ...langItems.instances]

            MenuItem {
                id: autoLang

                text: Es.tr("Auto")
            }

            Variants {
                id: langItems

                model: Es.supportedLanguages

                MenuItem {
                    required property string modelData

                    text: {
                        const locale = Qt.locale(modelData);
                        return locale.name === "C" ? modelData : locale.nativeLanguageName || locale.name;
                    }
                }
            }
        }

        // Units
        SectionHeader {
            text: Es.tr("Units")
        }

        TextFieldRow {
            icon: "location_on"
            label: "Ubicación del clima"
            subtext: "Ciudad o coordenadas. Vacío: se calcula por tu conexión."
            value: GlobalConfig.services.weatherLocation
            placeholderText: "Automática"
            onEditingFinished: v => GlobalConfig.services.weatherLocation = v
        }

        SelectRow {
            first: true
            icon: "thermostat"
            label: Es.tr("Temperature")
            subtext: Es.tr("Units for weather temperatures")
            menuItems: root.tempItems
            active: root.tempItems.find(i => i.value === GlobalConfig.services.weatherUnits)
            onSelected: item => GlobalConfig.services.weatherUnits = item.value
        }

        SelectRow {
            icon: "memory"
            label: Es.tr("System temperatures")
            subtext: Es.tr("Units for CPU and GPU temperatures")
            menuItems: root.tempItems
            active: root.tempItems.find(i => i.value === GlobalConfig.services.sensorUnits)
            onSelected: item => GlobalConfig.services.sensorUnits = item.value
        }

        SelectRow {
            last: true
            icon: "storage"
            label: Es.tr("Data sizes")
            subtext: Es.tr("Units for data sizes and network speeds")
            menuItems: root.dataItems
            active: root.dataItems.find(i => i.value === GlobalConfig.services.dataUnits)
            onSelected: item => GlobalConfig.services.dataUnits = item.value
        }

        // Time & date
        SectionHeader {
            text: Es.tr("Time & date")
        }

        SelectRow {
            first: true
            last: true
            icon: "schedule"
            label: Es.tr("Clock format")
            subtext: Es.tr("How times are shown across the shell")
            menuOnTop: true
            menuItems: root.clockItems
            active: root.clockItems.find(i => i.value === GlobalConfig.services.clockFormat)
            onSelected: item => GlobalConfig.services.clockFormat = item.value
        }
    }
}
