using RimWorld;
using Verse;

namespace UseMinifiedBuildings;


public class UseMinifiedBuildingsSettings : ModSettings
{
    // Maximum hauling distance from minified building to buildplace. 0 = Infinite.
    public int maxHaulDistance = 0;

    public int haulingMode = 0;

    public QualityCategory minQualityToDeploy = QualityCategory.Awful;

    public override void ExposeData()
    {
        base.ExposeData();
        Scribe_Values.Look(ref maxHaulDistance, "maxHaulDistance", 0);
        Scribe_Values.Look(ref haulingMode, "haulingMode", 0);
        Scribe_Values.Look(ref minQualityToDeploy, "minQualityToDeploy", QualityCategory.Awful);
    }

    public bool IsTooFar(int distance)
    {
        // Answers the question: Is the minified object too far from the set hauling distance?
        return maxHaulDistance != 0 && distance > maxHaulDistance;
    }
}
