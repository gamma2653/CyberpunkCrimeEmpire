// Crime Empire: the lines CyberBane shows for what we tell it (Bane.reds), in its History
// and on its Streets page. It finds them by key through Codeware's localization, which it needs.
// {0} is the gang's name, as CyberBane writes it.

module CrimeEmpire.BaneTexts

@if(ModuleExists("Cyberbane.Api6"))
import Codeware.Localization.*

@if(ModuleExists("Cyberbane.Api6"))
public class CEBaneTextProvider extends ModLocalizationProvider {
    public func GetPackage(language: CName) -> ref<ModLocalizationPackage> {
        return Equals(language, n"en-us") ? new CEBaneEnglish() : null;
    }

    public func GetFallback() -> CName {
        return n"en-us";
    }
}

@if(ModuleExists("Cyberbane.Api6"))
public class CEBaneEnglish extends ModLocalizationPackage {
    protected func DefineTexts() -> Void {
        this.Text("CrimeEmpire-Name", "Your rackets");
        this.Text("CrimeEmpire-Holder", "Your rackets");
        this.Text("CrimeEmpire-Tribute", "You paid {0} tribute for your rackets");
        this.Text("CrimeEmpire-Paid", "You paid what {0} asked for a racket");
        this.Text("CrimeEmpire-Bought", "You bought a racket back from {0}");
        this.Text("CrimeEmpire-Blood", "You paid {0} blood money");
        this.Text("CrimeEmpire-Backed", "You backed {0} in their war");
        this.Text("CrimeEmpire-Truce", "You and {0} agreed a truce over your rackets");
        this.Text("CrimeEmpire-NoTruce", "You turned down a truce with {0}");
        this.Text("CrimeEmpire-Broke", "You broke your truce with {0}");
        this.Text("CrimeEmpire-Strike", "Your lieutenants hit {0}");
        this.Text("CrimeEmpire-Stash", "Your lieutenants raided a stash of {0}");
        this.Text("CrimeEmpire-Allied", "Your empire and {0} became allies");
        this.Text("CrimeEmpire-AllyLeft", "You ended your alliance with {0}");
        this.Text("CrimeEmpire-AllyBetrayed", "You turned on your allies, {0}");
        this.Text("CrimeEmpire-Lost", "{0} took one of your rackets");
        this.Text("CrimeEmpire-Retaken", "You took a racket back from {0}");
        this.Text("CrimeEmpire-Defended", "You held a racket against {0}");
        this.Text("CrimeEmpire-Broken", "Your empire broke {0}");
        this.Text("CrimeEmpire-WarBegan", "{0} went to war with a neighbour");
        this.Text("CrimeEmpire-WarWon", "{0} won their war");
    }
}
