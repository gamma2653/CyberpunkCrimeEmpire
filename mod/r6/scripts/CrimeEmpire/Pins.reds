// Our pins on the map, the minimap and in the street: their own badge, a name
// and a line of text, and never hidden behind another icon.
//
// A pin carries only a caption, so everything the drawing code needs is in it:
// CrimeEmpire|title|text|picture|look. MappinData.debugCaption comes back from
// IMappin.GetDisplayName().
//
// Every racket with a place has a pin: V's own, a gang's, and red where something is going
// on (an attack, one to take back, a gang's lieutenant, a war's fight). The map's list of
// filters has a row for them, which shows all, V's, the gangs' or none; the red ones and
// a stronghold are always there.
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
        return CEPins.Caption(title, text, picture, 0);
    }

    // look: 0 something going on, 1 a racket of V's, 2 a gang's.
    public static func Caption(title: String, text: String, picture: String, look: Int32) -> String {
        return CEPins.Mark() + "|" + StrReplaceAll(title, "|", "/") + "|" + StrReplaceAll(text, "|", "/") + "|" + picture + "|" + IntToString(look);
    }

    // What the map's row shows of the quiet rackets: 0 all, 1 V's, 2 the gangs', 3 none.
    public static func Filters() -> Int32 { return 4; }

    public static func FilterName(filter: Int32) -> String {
        switch filter {
            case 1: return "Crime Empire: your rackets";
            case 2: return "Crime Empire: the gangs' rackets";
            case 3: return "Crime Empire: rackets hidden";
        }
        return "Crime Empire: all rackets";
    }

    public static func Shown(mine: Bool, filter: Int32) -> Bool {
        return filter == 0 || (filter == 1 && mine) || (filter == 2 && !mine);
    }

    public static func GetFilter(sys: ref<CrimeEmpireSystem>) -> Int32 {
        let filter = sys.GetFact("pin_filter");
        return filter < 0 || filter >= CEPins.Filters() ? 0 : filter;
    }

    public static func NextFilter(sys: ref<CrimeEmpireSystem>) -> Int32 {
        let filter = (CEPins.GetFilter(sys) + 1) % CEPins.Filters();
        sys.SetFact("pin_filter", filter);
        return filter;
    }

    // The quiet rackets to pin: those with a place that the filter lets through.
    public static func Quiet(sys: ref<CrimeEmpireSystem>, busy: array<String>) -> array<String> {
        let list: array<String>;
        if !sys.GetSettings().racketPins { return list; }
        let filter = CEPins.GetFilter(sys);
        for b in sys.GetBusinesses() {
            if sys.HasLocation(b.id) && !ArrayContains(busy, b.id) && CEPins.Shown(sys.IsOwned(b.id), filter) { ArrayPush(list, b.id); }
        }
        return list;
    }

    // Under a quiet racket's name: whose it is.
    public static func QuietNote(sys: ref<CrimeEmpireSystem>, id: String) -> String {
        let b = sys.FindBusiness(id);
        if !IsDefined(b) { return ""; }
        if sys.IsOwned(id) { return "Yours, " + b.district; }
        let gang = sys.FindGang(b.gang);
        return (IsDefined(gang) ? gang.name : "A gang") + ", " + b.district;
    }

    // The parts of the caption, or nothing if the pin isn't ours.
    public static func Parts(mappin: wref<IMappin>) -> array<String> {
        let none: array<String>;
        if !IsDefined(mappin) { return none; }
        let caption = mappin.GetDisplayName();
        if !StrBeginsWith(caption, CEPins.Mark() + "|") { return none; }
        let parts = StrSplit(caption, "|");
        return ArraySize(parts) == 5 ? parts : none;
    }

    public static func IsOurs(mappin: wref<IMappin>) -> Bool {
        let parts = CEPins.Parts(mappin);
        return ArraySize(parts) == 5;
    }

    // The colour of the diamond's edge.
    public static func Edge(look: String) -> HDRColor {
        if Equals(look, "1") { return new HDRColor(0.15, 0.95, 1.1, 1.0); }
        if Equals(look, "2") { return new HDRColor(0.55, 0.5, 0.5, 1.0); }
        return new HDRColor(1.1, 0.1, 0.12, 1.0);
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
        if ArraySize(parts) != 5 {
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
        if !IsDefined(edge) { edge = CEPins.Diamond(parent, image, n"CrimeEmpireEdge", 0.95, CEPins.Edge(parts[4]), 0); }
        edge.SetTintColor(CEPins.Edge(parts[4]));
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
    if ArraySize(parts) == 5 {
        inkTextRef.SetText(this.m_titleText, parts[1]);
        inkTextRef.SetText(this.m_descText, parts[2]);
        inkWidgetRef.SetVisible(this.m_descText, true);
    }
}

// ---- the row in the map's list of filters ----------------------------------------
//
// The game's filters are a fixed list the engine knows; ours is one more row of the same
// widget, and does its own work: a click goes to the next of all, V's, the gangs', none.

public class CEPinFilterRow extends IScriptable {}

@addMethod(WorldMapFiltersListItem)
public func CEShow(text: String, on: Bool) -> Void {
    inkTextRef.SetText(this.m_filterName, text);
    this.EnableFilter(on);
}

@addMethod(WorldMapMenuGameController)
private func CEEmpire() -> ref<CrimeEmpireSystem> {
    let player = this.GetPlayerControlledObject();
    return IsDefined(player) ? CrimeEmpireSystem.GetInstance(player.GetGame()) : null;
}

@wrapMethod(WorldMapMenuGameController)
private final func InitializeCustomFiltersList() -> Void {
    wrappedMethod();
    let sys = this.CEEmpire();
    if IsDefined(sys) && sys.GetSettings().racketPins {
        this.AsyncSpawnFromLocal(inkWidgetRef.Get(this.m_filtersList), n"FiltersListItem", this, n"OnCEFilterSpawned", new CEPinFilterRow());
    }
}

@addMethod(WorldMapMenuGameController)
protected cb func OnCEFilterSpawned(row: ref<inkWidget>, userData: ref<IScriptable>) -> Bool {
    let sys = this.CEEmpire();
    let item = row.GetController() as WorldMapFiltersListItem;
    if !IsDefined(sys) || !IsDefined(item) { return false; }
    let filter = CEPins.GetFilter(sys);
    item.SetFilterState(n"Default");
    item.CEShow(CEPins.FilterName(filter), filter != 3);
    row.RegisterToCallback(n"OnRelease", this, n"OnCEFilterSwitched");
    return true;
}

@addMethod(WorldMapMenuGameController)
protected cb func OnCEFilterSwitched(evt: ref<inkPointerEvent>) -> Bool {
    let sys = this.CEEmpire();
    let item = evt.GetTarget().GetController() as WorldMapFiltersListItem;
    if !IsDefined(sys) || !IsDefined(item) || !evt.IsAction(n"click") { return false; }
    let filter = CEPins.NextFilter(sys);
    item.CEShow(CEPins.FilterName(filter), filter != 3);
    // The game stands still behind the map, and so does the tick that keeps the pins.
    let world = CrimeEmpireWorld.GetInstance(sys.GetGameInstance());
    if IsDefined(world) { world.RefreshPins(); }
    return true;
}
