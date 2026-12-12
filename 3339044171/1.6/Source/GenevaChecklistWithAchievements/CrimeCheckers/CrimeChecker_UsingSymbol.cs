using System;
using System.Collections.Generic;
using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using UnityEngine;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_UsingSymbol: CrimeChecker
	{
		//Red crosses, crescents, crystals, and lions are banned
		//blue triangles are banned
		public List<IdeoIconDef> crossIcons;
		public List<IdeoIconDef> crescentIcons;
		public List<IdeoIconDef> triangleIcons;
		public List<IdeoIconDef> crystalIcons;
		public List<IdeoIconDef> lionIcons;

		private static readonly Color CivilDefenseBlue = new Color(0.06f, 0.45f, 0.61f);
		
		public void CheckHasBeenCommited()
		{
			if (DoesIdeoHaveIllegalIcon(Faction.OfPlayer.ideos.PrimaryIdeo)) RegisterCrimeAsCommited();
		}

		private bool DoesIdeoHaveIllegalIcon(Ideo ideo)
		{
			Color color = ideo.Color;
			IdeoIconDef icon = ideo.iconDef;
			
			if (ColorsAreClose(color, Color.red))
			{
				if (crossIcons.Contains(icon)) return true;
				if (crescentIcons.Contains(icon)) return true;
				if (crystalIcons.Contains(icon)) return true;
				if (lionIcons.Contains(icon)) return true;
			}
			else if (ColorsAreClose(color, CivilDefenseBlue))
			{
				if (triangleIcons.Contains(icon)) return true;
			}
			return false;
		}
		
		private static bool ColorsAreClose(Color a, Color z, float threshold = 1.01f)
		{
			float r = Math.Abs(a.r - z.r);
			float g = Math.Abs(a.g - z.g);
			float b = Math.Abs(a.b - z.b);
			
			return r + g + b <= threshold;
		}
	}
}