// Our pins on the map, the minimap and in the street: their own badge, a name
// and a line of text, and never hidden behind another icon.
//
// A pin carries only a caption, so everything the drawing code needs is in it:
// CrimeEmpire|title|text|picture. MappinData.debugCaption comes back from
// IMappin.GetDisplayName().
//
// Why they need this (read from the game's 2.51 scripts): the map groups icons
// that are close together, and BaseWorldMapMappinController.
// GetDesiredOpacityAndInteractivity gives a pin whose groupState is
// GroupedHidden an opacity of 0. Rescues, jobs and strongholds are at
// fast-travel points, so their pins shared a spot with an icon and lost.

module CrimeEmpire

public abstract class CEPins {
    public static func Mark() -> String { return "CrimeEmpire"; }

    public static func Caption(title: String, text: String, picture: String) -> String {
        return CEPins.Mark() + "|" + StrReplaceAll(title, "|", "/") + "|" + StrReplaceAll(text, "|", "/") + "|" + picture;
    }

    // The parts of the caption, or nothing if the pin isn't ours.
    public static func Parts(mappin: wref<IMappin>) -> array<String> {
        let none: array<String>;
        if !IsDefined(mappin) { return none; }
        let caption = mappin.GetDisplayName();
        if !StrBeginsWith(caption, CEPins.Mark() + "|") { return none; }
        let parts = StrSplit(caption, "|");
        return ArraySize(parts) == 4 ? parts : none;
    }

    public static func IsOurs(mappin: wref<IMappin>) -> Bool {
        let parts = CEPins.Parts(mappin);
        return ArraySize(parts) == 4;
    }

    // Names of pictures in the game's own mappin_icons atlas, as
    // MappinUIUtils.MappinToTexturePart returns them.
    public static func Picture(sys: ref<CrimeEmpireSystem>, id: String) -> String {
        if Equals(id, "job") { return "smugglers"; }
        if Equals(id, "errand") { return "talk"; }
        if Equals(id, "stronghold") || sys.IsTurfWar(id) { return "outpost"; }
        if Equals(id, "trouble") && CETrouble.Kind(sys) == 3 { return "hunt_for_psycho"; }
        if Equals(id, sys.GetLieutenantAt()) { return "hunt_for_psycho"; }
        return "gun";
    }

    public static func Title(sys: ref<CrimeEmpireSystem>, id: String) -> String {
        if Equals(id, "job") { return "Your job"; }
        if Equals(id, "errand") { return CEErrands.Title(sys); }
        if Equals(id, "stronghold") { return "Stronghold"; }
        if sys.IsTurfWar(id) { return "Gang war"; }
        if Equals(id, "trouble") {
            switch CETrouble.Kind(sys) {
                case 1: return "Drive-by";
                case 2: return "Sabotage";
                case 3: return "Kidnapped lieutenant";
                case 4: return "Raid on the stash";
            }
        }
        if Equals(id, sys.GetLieutenantAt()) { return "Gang lieutenant"; }
        return sys.IsHeld(id) ? "Take it back" : "Racket under attack";
    }

    // The line under the title: where it is, or for V's own job what the job is.
    public static func Note(sys: ref<CrimeEmpireSystem>, id: String) -> String {
        if Equals(id, "job") {
            let job = sys.GetMyJob();
            return IsDefined(job) ? job.title : "";
        }
        return sys.PlaceName(id);
    }

    // Beside the spot, not on it: it is a fast-travel point, or a racket behind a
    // shop's icon, and both should be there to point at.
    public static func Aside(pos: Vector4) -> Vector4 { return pos + new Vector4(0.0, 10.0, 0.0, 0.0); }

    // Drawn after its neighbours, so over them.
    public static func ToTop(root: wref<inkWidget>) -> Void {
        if !IsDefined(root) { return; }
        let layer = root.GetParentWidget() as inkCompoundWidget;
        if IsDefined(layer) && layer.GetNumChildren() > 1 { layer.ReorderChild(root, layer.GetNumChildren() - 1); }
    }

    // A dark diamond with a red edge behind a light picture.
    public static func Paint(icon: inkImageRef, mappin: wref<IMappin>) -> Void {
        let parts = CEPins.Parts(mappin);
        let image = inkWidgetRef.Get(icon) as inkImage;
        if !IsDefined(image) { return; }
        let parent = image.GetParentWidget() as inkCompoundWidget;
        let edge: ref<inkWidget>;
        let face: ref<inkWidget>;
        if IsDefined(parent) {
            edge = parent.GetWidgetByPathName(n"CrimeEmpireEdge");
            face = parent.GetWidgetByPathName(n"CrimeEmpireFace");
        }
        if ArraySize(parts) != 4 {
            // The game reuses these for other pins.
            if IsDefined(edge) { edge.SetVisible(false); }
            if IsDefined(face) { face.SetVisible(false); }
            return;
        }
        image.SetAtlasResource(r"base\\gameplay\\gui\\common\\icons\\mappin_icons.inkatlas");
        image.SetTexturePart(StringToName(parts[3]));
        image.UnbindProperty(n"tintColor");
        image.SetTintColor(new HDRColor(1.0, 0.92, 0.85, 1.0));
        if !IsDefined(parent) { return; }
        if !IsDefined(edge) { edge = CEPins.Diamond(parent, image, n"CrimeEmpireEdge", 0.95, new HDRColor(1.1, 0.1, 0.12, 1.0), 0); }
        if !IsDefined(face) { face = CEPins.Diamond(parent, image, n"CrimeEmpireFace", 0.82, new HDRColor(0.05, 0.01, 0.02, 1.0), 1); }
        edge.SetVisible(true);
        face.SetVisible(true);
    }

    private static func Diamond(parent: ref<inkCompoundWidget>, like: ref<inkImage>, name: CName, scale: Float, color: HDRColor, index: Int32) -> ref<inkWidget> {
        let shape = new inkRectangle();
        shape.SetName(name);
        shape.SetAnchor(like.GetAnchor());
        shape.SetAnchorPoint(like.GetAnchorPoint());
        shape.SetHAlign(like.GetHAlign());
        shape.SetVAlign(like.GetVAlign());
        shape.SetMargin(like.GetMargin());
        shape.SetSize(like.GetSize());
        shape.SetRenderTransformPivot(new Vector2(0.5, 0.5));
        shape.SetRotation(45.0);
        shape.SetScale(new Vector2(scale, scale));
        shape.SetTintColor(color);
        shape.Reparent(parent, index);
        return shape;
    }
}

@wrapMethod(BaseWorldMapMappinController)
protected func UpdateIcon() -> Void {
    wrappedMethod();
    CEPins.Paint(this.iconWidget, this.m_mappin);
    if CEPins.IsOurs(this.m_mappin) { CEPins.ToTop(this.GetRootWidget()); }
}

@wrapMethod(BaseWorldMapMappinController)
protected func GetDesiredOpacityAndInteractivity(out opacity: Float, out interactive: Bool) -> Void {
    wrappedMethod(opacity, interactive);
    if CEPins.IsOurs(this.m_mappin) {
        opacity = 1.0;
        interactive = true;
    }
}

@wrapMethod(MinimapPOIMappinController)
protected final func UpdateIcon() -> Void {
    wrappedMethod();
    CEPins.Paint(this.iconWidget, this.GetMappin());
}

@wrapMethod(QuestMappinController)
protected func UpdateIcon() -> Void {
    wrappedMethod();
    CEPins.Paint(this.iconWidget, this.GetMappin());
}

@wrapMethod(WorldMapTooltipController)
public func SetData(const data: script_ref<WorldMapTooltipData>, menu: ref<WorldMapMenuGameController>) -> Void {
    wrappedMethod(data, menu);
    let parts = CEPins.Parts(Deref(data).mappin);
    if ArraySize(parts) == 4 {
        inkTextRef.SetText(this.m_titleText, parts[1]);
        inkTextRef.SetText(this.m_descText, parts[2]);
        inkWidgetRef.SetVisible(this.m_descText, true);
    }
}
