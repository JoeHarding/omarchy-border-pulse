import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "jwh.border-pulse"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  property bool pulseEnabled: false
  // "" (uninitialized) | "pulse" | "halo" | "orbit" | "neon-orbit" | "drift" | "neon-drift" | "rainbow" | "solid"
  property string pulseStyle: ""
  property bool popupOpen: false

  readonly property string activeStyle: pulseStyle !== "" ? pulseStyle : "pulse"
  readonly property string home: Quickshell.env("HOME")
  readonly property string scriptPath: home + "/.config/omarchy/plugins/jwh.border-pulse/border-pulse.sh"
  readonly property string statePath: home + "/.local/state/omarchy/toggles/border-pulse"

  readonly property var styleEntries: [
    { key: "pulse",      labelKey: "style.pulse",      descKey: "desc.pulse"      },
    { key: "halo",       labelKey: "style.halo",       descKey: "desc.halo"       },
    { key: "orbit",      labelKey: "style.orbit",      descKey: "desc.orbit"      },
    { key: "neon-orbit", labelKey: "style.neon-orbit", descKey: "desc.neon-orbit" },
    { key: "drift",      labelKey: "style.drift",      descKey: "desc.drift"      },
    { key: "neon-drift", labelKey: "style.neon-drift", descKey: "desc.neon-drift" },
    { key: "rainbow",    labelKey: "style.rainbow",    descKey: "desc.rainbow"    },
    { key: "solid",      labelKey: "style.solid",      descKey: "desc.solid"      }
  ]

  function close() {
    popupOpen = false
  }

  Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  function isValidStyle(value) {
    return value === "pulse"
      || value === "halo"
      || value === "orbit"
      || value === "neon-orbit"
      || value === "drift"
      || value === "neon-drift"
      || value === "rainbow"
      || value === "solid"
  }

  function styleLabel(styleKey) {
    if (isValidStyle(styleKey)) return strings.t("style." + styleKey)
    return strings.t("style.pulse")
  }

  function applyStatus(raw) {
    try {
      var parsed = JSON.parse(String(raw || "").trim())
      if (parsed && typeof parsed.enabled === "boolean") {
        root.pulseEnabled = parsed.enabled
      }
      if (parsed && typeof parsed.style === "string" && root.isValidStyle(parsed.style)) {
        root.pulseStyle = parsed.style
      }
    } catch (e) {}
  }

  function runScript(args) {
    if (runner.running) return
    runner.command = [root.scriptPath].concat(args)
    runner.running = true
  }

  function refreshStatus() {
    runScript(["status"])
  }

  Component.onCompleted: Qt.callLater(function() {
    if (root.pulseStyle === "") root.refreshStatus()
  })

  FileView {
    path: root.statePath
    watchChanges: true
    preload: false
    printErrors: false
    onFileChanged: root.refreshStatus()
  }

  Process {
    id: runner
    stdout: StdioCollector {
      onStreamFinished: root.applyStatus(text)
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    active: root.pulseEnabled
    activeColor: Commons.Color.accent
    dimmed: !root.pulseEnabled
    text: root.pulseEnabled ? "\u{F0674}" : "\u{F0131}"
    tooltipText: root.pulseEnabled
      ? strings.t("tooltip.on").arg(root.styleLabel(root.activeStyle))
      : strings.t("tooltip.off")

    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) {
        root.popupOpen = !root.popupOpen
      } else if (mouseButton === Qt.LeftButton) {
        root.runScript(["toggle"])
      }
    }

    onWheelMoved: function(delta) {
      if (delta !== 0) root.runScript(["cycle"])
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(236))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(4)

      Text {
        width: parent.width
        leftPadding: Style.spacing.controlPaddingX
        rightPadding: Style.spacing.controlPaddingX
        bottomPadding: Style.space(2)
        textFormat: Text.PlainText
        text: strings.t("title")
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }

      PanelSeparator {
        foreground: Commons.Color.popups.text
      }

      Repeater {
        model: root.styleEntries

        delegate: Rectangle {
          id: styleRow
          required property var modelData
          readonly property bool isSelected: root.pulseEnabled && root.activeStyle === modelData.key

          width: column.width
          height: Style.space(40)
          radius: Style.cornerRadius
          color: rowMouse.containsMouse ? Style.hoverFill : "transparent"

          Column {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: checkMark.left
            anchors.leftMargin: Style.spacing.controlPaddingX
            anchors.rightMargin: Style.space(8)
            spacing: Style.space(1)

            Text {
              width: parent.width
              textFormat: Text.PlainText
              text: strings.t(styleRow.modelData.labelKey)
              color: styleRow.isSelected ? Commons.Color.accent : Commons.Color.popups.text
              font.family: Style.font.family
              font.pixelSize: Style.font.body
              font.bold: styleRow.isSelected
              elide: Text.ElideRight
            }

            Text {
              width: parent.width
              textFormat: Text.PlainText
              text: strings.t(styleRow.modelData.descKey)
              color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.62)
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              elide: Text.ElideRight
            }
          }

          Text {
            id: checkMark
            visible: styleRow.isSelected
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: Style.spacing.controlPaddingX
            textFormat: Text.PlainText
            text: "✓"
            color: Commons.Color.accent
            font.family: Style.font.family
            font.pixelSize: Style.font.body
          }

          MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.runScript(["set", styleRow.modelData.key])
          }
        }
      }

      PanelSeparator {
        foreground: Commons.Color.popups.text
      }

      PopupMenuRow {
        width: column.width
        text: strings.t("style.off")
        checked: !root.pulseEnabled
        onTriggered: {
          root.runScript(["set", "off"])
          root.popupOpen = false
        }
      }
    }
  }
}
