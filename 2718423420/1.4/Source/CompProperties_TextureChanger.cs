using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Xml;
using RimWorld;
using Verse;
using HarmonyLib;
using System.Reflection;
using UnityEngine;
using Verse.AI.Group;
using RimWorld.Planet;

namespace OpossumFriends
{   
    public class CompProperties_TextureChanger : CompProperties
    {   
        public CompProperties_TextureChanger()
        {   
            this.compClass = typeof(CompTextureChanger);
        }
        public float severity = 0;
    }
}
