using HarmonyLib;
using RimWorld;
using System;
using System.Collections.Generic;
using Verse;

namespace SentientAnimals
{
    public static class ExtendHelperMethods
    {
        public static List<string> GetMethodNames(this Type type)
        {
            return AccessTools.GetMethodNames(type);
        }
    }
};

