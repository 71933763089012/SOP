using Common;

internal class Program
{
    static void Main()
    {
        Console.WriteLine("----- A complete approach to solving the secret santa problem using arbitrary information -----");
        int participants = (int)MyToolBox.GetNumber("Please enter the number of participants: ", (n) => n > 2);
        bool[,] information = new bool[participants, participants];
        (int alpha, int beta)? pos = MyToolBox.GetPos("Please enter any pairs where alpha did NOT draw beta, format \"alpha,beta\" (Leave empty to break): ", (alpha, beta) => alpha != beta && alpha < information.GetLength(0) && beta < information.GetLength(1) && alpha >= 0 && beta >= 0);
        while (pos != null)
        {
            information[pos.Value.alpha, pos.Value.beta] = true;
            pos = MyToolBox.GetPos("Please enter more pairs (Leave empty to break): ", (alpha, beta) => alpha != beta && alpha < information.GetLength(0) && beta < information.GetLength(1) && alpha >= 0 && beta >= 0 && !information[alpha, beta]);
        }

        Console.WriteLine(new Complete(participants, information));
    }

    public class Complete(int participants, bool[,] information) : ProbabilityDistribution(participants)
    {
        readonly bool[,] Information = information;

        protected override void Calculate()
        {
            int n = Participants;

            if (n >= 31)
                throw new ArgumentOutOfRangeException(nameof(Participants), "The bitmask implementation requires fewer than 31 participants.");

            int stateCount = 1 << n;
            int fullMask = stateCount - 1;

            // Build the weight matrix.
            Fraction[,] weights = new Fraction[n, n];

            for (int i = 0; i < n; i++)
            {
                for (int j = 0; j < n; j++)
                {
                    if (i == j || Information[i, j])
                        weights[i, j] = Fraction.Zero();
                    else if (i < j)
                        weights[i, j] = new Fraction(1L, n - j);
                    else
                        weights[i, j] = new Fraction(1L, n - j - 1);
                }
            }

            // Precompute the number of set bits in every mask.
            int[] bitCount = new int[stateCount];

            for (int mask = 1; mask < stateCount; mask++)
                bitCount[mask] = bitCount[mask >> 1] + (mask & 1);

            // forward[mask] is the total weight of all partial assignments in which the first bitCount[mask] people have received exactly the names represented by mask.
            Fraction[] forward = new Fraction[stateCount];

            // There is one empty partial assignment, of weight 1.
            forward[0] = Fraction.One();

            for (int mask = 0; mask < stateCount; mask++)
            {
                Fraction prefixWeight = forward[mask];

                // Skip states that cannot be reached.
                if (prefixWeight == 0)
                    continue;

                int person = bitCount[mask];

                // No person remains to draw in the complete state.
                if (person == n)
                    continue;

                for (int name = 0; name < n; name++)
                {
                    int bit = 1 << name;

                    // This name has already been assigned.
                    if ((mask & bit) != 0)
                        continue;

                    Fraction edgeWeight = weights[person, name];

                    // The assignment is forbidden.
                    if (edgeWeight == 0)
                        continue;

                    int nextMask = mask | bit;

                    forward[nextMask] += prefixWeight * edgeWeight;
                }
            }

            //backward[mask] is the total weight of all allowed completions from the state represented by mask.
            Fraction[] backward = new Fraction[stateCount];

            backward[fullMask] = Fraction.One();

            for (int mask = fullMask - 1; mask >= 0; mask--)
            {
                int person = bitCount[mask];

                Fraction totalWeight = Fraction.Zero();

                for (int name = 0; name < n; name++)
                {
                    int bit = 1 << name;

                    // This name has already been assigned.
                    if ((mask & bit) != 0)
                        continue;

                    Fraction edgeWeight = weights[person, name];

                    if (edgeWeight == 0)
                        continue;

                    int nextMask = mask | bit;

                    Fraction suffixWeight = backward[nextMask];

                    // No valid completion follows this assignment.
                    if (suffixWeight == 0)
                        continue;

                    totalWeight += edgeWeight * suffixWeight;
                }

                backward[mask] = totalWeight;
            }

            //The total weight of all complete assignments consistent with the information.
            Fraction normalization = forward[fullMask];

            if (normalization == 0)
                throw new InvalidOperationException("No successful Secret Santa assignment satisfies the supplied information.");

            // numerators[i, j] is the total weight of all allowed complete assignments in which person i receives name j.
            // For each state mask, the next person is bitCount[mask].
            Fraction[,] numerators = new Fraction[n, n];

            for (int mask = 0; mask < stateCount; mask++)
            {
                Fraction prefixWeight = forward[mask];

                if (prefixWeight == 0)
                    continue;

                int person = bitCount[mask];

                if (person == n)
                    continue;

                for (int name = 0; name < n; name++)
                {
                    int bit = 1 << name;

                    if ((mask & bit) != 0)
                        continue;

                    Fraction edgeWeight = weights[person, name];

                    if (edgeWeight == 0)
                        continue;

                    int nextMask = mask | bit;

                    Fraction suffixWeight = backward[nextMask];

                    if (suffixWeight == 0)
                        continue;

                    Fraction contribution =
                        prefixWeight * edgeWeight * suffixWeight;

                    numerators[person, name] += contribution;
                }
            }

            // Normalize the numerators and populate the global array.
            // If no complete assignment can contain a particular edge, its numerator is null and its probability is zero.
            Fractions = new Fraction[n, n];

            for (int i = 0; i < n; i++)
                for (int j = 0; j < n; j++)
                    Fractions[i, j] = numerators[i, j] / normalization;
            Check();
        }
    }
}