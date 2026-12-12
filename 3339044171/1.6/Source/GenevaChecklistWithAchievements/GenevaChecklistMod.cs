using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;
using Verse;
using Verse.Noise;

namespace GenevaChecklist
{
	public class GenevaChecklistSettings : ModSettings
	{
		public AlertSetting AlertSetting;
        
		public void DoSettingsWindowContents(Rect inRect)
		{
			Rect rect = new Rect(inRect.x, inRect.y, inRect.width, inRect.height);
			Listing_Standard listingStandard = new Listing_Standard();
			
			listingStandard.Begin(rect);

			listingStandard.Label("THGC_AlertLabel".Translate());
			
			Widgets.Dropdown(listingStandard.GetRect(30), AlertSetting, t => t, FillModeDropdown, EnumName(AlertSetting));
			
			listingStandard.End();
		}
		
		private IEnumerable<Widgets.DropdownMenuElement<AlertSetting>> FillModeDropdown(AlertSetting setting)
		{
			return from AlertSetting possibleSetting in Enum.GetValues(typeof(AlertSetting)) select new Widgets.DropdownMenuElement<AlertSetting>()
			{
				option = new FloatMenuOption(EnumName(possibleSetting), () => AlertSetting = possibleSetting),
				payload = possibleSetting
			};
		}

		private string EnumName(AlertSetting setting)
		{
			return (setting switch
			{
				AlertSetting.None => "THGC_AlertNone",
				AlertSetting.Bad => "THGC_AlertBad",
				AlertSetting.Good => "THGC_AlertGood",
				AlertSetting.BadLetter => "THGC_AlertBadLetter",
				AlertSetting.GoodLetter => "THGC_AlertGoodLetter",
				_ => throw new ArgumentOutOfRangeException(nameof(setting), setting, null)
			}).Translate();
		}





		public override void ExposeData()
		{
			base.ExposeData();
			Scribe_Values.Look(ref AlertSetting, "THGC_AlertSetting");
		}
		
	}
    
	public class GenevaChecklistMod: Mod
	{
		public static GenevaChecklistSettings settings; 
        
		public GenevaChecklistMod(ModContentPack content) : base(content)
		{
			settings = GetSettings<GenevaChecklistSettings>();
		}
        
		public override void DoSettingsWindowContents(Rect inRect)
		{
			base.DoSettingsWindowContents(inRect);
			settings.DoSettingsWindowContents(inRect);
		}
        
		public override string SettingsCategory()
		{
			return Content.Name;
		}
	}

	public enum AlertSetting
	{
		None,
		Bad,
		Good,
		BadLetter,
		GoodLetter
	}
}