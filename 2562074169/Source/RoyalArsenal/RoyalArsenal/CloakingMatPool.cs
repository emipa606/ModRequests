using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

using RimWorld;
using Verse;
using UnityEngine;

namespace RoyalArsenal
{
    class CloakingMatPool
    {
		private static Dictionary<Material, Material> cloak_materials = new Dictionary<Material, Material>();

		private static Color color = new Color(0.75f, 0.0f, 0.0f, 0.5f);

		public static Material GetCloakedMat(Material baseMat)
		{
			if (!cloak_materials.TryGetValue(baseMat, out var value))
			{
				// need to call InvisibilityMatPool so it can create a material for this function
				value = InvisibilityMatPool.GetInvisibleMat(baseMat);
				value.color = color;
				cloak_materials.Add(baseMat, value);
			}
			return value;
		}
	}
}
