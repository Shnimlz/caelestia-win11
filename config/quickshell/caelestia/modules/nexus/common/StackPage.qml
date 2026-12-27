import QtQuick
import QtQuick.Controls
import qs.modules.nexus
import qs.modules.nexus.fluent

// Pila de páginas de una sección. Al entrar en una subpágina, la nueva llega desde la derecha.
StackView {
    id: root

    required property NexusState nState

    function openSubPage(key: var, immediate: bool): void {
        const page = PageCompRegistry.subs[key];
        if (page) {
            push(page, {
                nState,
                depth
            }, immediate ? StackView.Immediate : StackView.PushTransition);
        } else {
            console.warn("Configuración: no existe la subpágina", key);
            nState.closeSubPage();
        }
    }

    clip: busy

    Component.onCompleted: {
        const id = PageRegistry.pages[Math.max(0, nState.currentPageIdx)]?.id;
        push(PageCompRegistry.roots[id], {
            nState,
            depth: 0
        }, StackView.Immediate);
        for (const key of nState.subPageIdxStack)
            openSubPage(key, true);
    }

    pushEnter: Transition {
        NumberAnimation {
            property: "opacity"
            from: 0
            to: 1
            duration: Fluent.normal
        }
        NumberAnimation {
            property: "x"
            from: 120
            to: 0
            duration: 300
            easing.type: Easing.OutQuint
        }
    }

    pushExit: Transition {
        NumberAnimation {
            property: "opacity"
            to: 0
            duration: Fluent.fast
        }
    }

    popEnter: Transition {
        NumberAnimation {
            property: "opacity"
            from: 0
            to: 1
            duration: Fluent.normal
        }
        NumberAnimation {
            property: "x"
            from: -120
            to: 0
            duration: 300
            easing.type: Easing.OutQuint
        }
    }

    popExit: Transition {
        NumberAnimation {
            property: "opacity"
            to: 0
            duration: Fluent.fast
        }
    }

    Connections {
        function onSubPageOpened(key: var): void {
            root.openSubPage(key, false);
        }

        function onSubPageClosed(): void {
            if (root.depth > 1)
                root.pop();
        }

        target: root.nState
    }
}
