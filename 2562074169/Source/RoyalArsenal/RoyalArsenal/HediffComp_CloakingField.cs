using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

using RimWorld;
using Verse;

namespace RoyalArsenal
{
    class HediffComp_CloakingField : HediffComp
    {
		public override void CompPostPostAdd(DamageInfo? dinfo)
		{
			base.CompPostPostAdd(dinfo);
			UpdateTarget();
		}

		public override void CompPostPostRemoved()
		{
			base.CompPostPostRemoved();
			UpdateTarget();
		}

		private void UpdateTarget()
		{
			if (ModLister.CheckRoyalty("Invisibility hediff"))
			{
				Pawn pawn = parent.pawn;
				if (pawn.Spawned)
				{
					pawn.Map.attackTargetsCache.UpdateTarget(pawn);
				}
				PortraitsCache.SetDirty(pawn);
				GlobalTextureAtlasManager.TryMarkPawnFrameSetDirty(pawn);
			}
		}
	}
}
