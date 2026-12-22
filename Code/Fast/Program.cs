using Common;

internal class Program
{
    static void Main()
    {
        Console.WriteLine("----- A complete approach to solving the secret santa problem using Markov chains -----");
        int participants = (int)MyToolBox.GetNumber("Please enter the number of participants: ", (n) => n > 2);
        bool[,] information = new bool[participants, participants];
        (int alpha, int beta)? pos = MyToolBox.GetPos("Please enter any pairs where alpha did NOT draw beta, format \"alpha,beta\" (Leave empty to break): ", (alpha, beta) => alpha != beta && alpha < participants && beta < participants && alpha >= 0 && beta >= 0);
        while (pos != null)
        {
            information[pos.Value.alpha, pos.Value.beta] = true;
            pos = MyToolBox.GetPos("Please enter more pairs (Leave empty to break): ", (alpha, beta) => alpha != beta && alpha < participants && beta < participants && alpha >= 0 && beta >= 0 && !information[alpha, beta]);
        }

        Console.WriteLine(new Fast(participants, information));
    }

    public class Fast(int participants, bool[,] information) : ProbabilityDistribution(participants)
    {
        // poolAllowed[k]: må person k trække pulje-navne?
        bool[] poolAllowed = [];

        // Navnene der følges enkeltvis i grundkørslen
        public List<int> TrackedNames { get; private set; } = [];

        protected override void Calculate()
        {
            int n = Participants;
            Fractions = new Fraction[n, n];
            for (int i = 0; i < n; i++)
                for (int j = 0; j < n; j++)
                    Fractions[i, j] = Fraction.Zero();

            // Vælg hvilke navne der skal følges.
            bool[] tracked = new bool[n];
            poolAllowed = new bool[n];
            for (int k = 0; k < n; k++)
            {
                List<int> F = [], A = [];
                for (int j = 0; j < n; j++)
                {
                    if (j == k) continue;
                    if (information[k, j]) F.Add(j); else A.Add(j);
                }
                if (F.Count <= A.Count)
                {
                    poolAllowed[k] = true;
                    foreach (int j in F) tracked[j] = true;
                }
                else
                {
                    poolAllowed[k] = false;
                    foreach (int j in A) tracked[j] = true;
                }
            }

            TrackedNames = [.. Enumerable.Range(0, n).Where(j => tracked[j])];

            // Grundkørsel: giver søjlerne for alle fulgte navne.
            Fraction Z = Run(TrackedNames, TrackedNames);
            if (Z == 0)
                throw new InvalidOperationException("No successful Secret Santa assignment satisfies the supplied information.");

            // en ekstra kørsel for hvert pulje-navn hvor det navn også følges.
            for (int beta = 0; beta < n; beta++)
            {
                if (tracked[beta]) continue;
                List<int> t = [.. TrackedNames, beta];
                Fraction z = Run(t, [beta]);
                if (z != Z)
                    throw new Exception("Internal error: normalisation differs between runs.");
            }

            for (int i = 0; i < n; i++)
                for (int j = 0; j < n; j++)
                    Fractions[i, j] = Fractions[i, j] / Z;

            Check();
        }

        // En overgang fra en tilstand: sandsynlighed, ny m, ny maske, og hvilket fulgt navn der blev trukket.
        readonly record struct Move(Fraction Prob, int M, int Mask, int Name);

        /// <summary>
        /// Kører forlæns og baglæns over tilstandene med de givne fulgte navne og lægger sandsynligheder for søjlerne i "columns" ind i Fractions.
        /// Returnerer Z = P(succes og information).
        /// </summary>
        Fraction Run(List<int> trackedList, List<int> columns)
        {
            int n = Participants;
            int s = trackedList.Count;
            int maskCount = 1 << s;
            int fullMask = maskCount - 1;

            int[] bitOf = new int[n];
            for (int j = 0; j < n; j++) bitOf[j] = -1;
            for (int b = 0; b < s; b++) bitOf[trackedList[b]] = b;

            // poolFuture[k] = antal personer >= k hvis navn er et pulje-navn.
            int[] poolFuture = new int[n + 1];
            for (int k = n - 1; k >= 0; k--)
                poolFuture[k] = poolFuture[k + 1] + (bitOf[k] < 0 ? 1 : 0);

            // Alle mulige træk fra tilstand (k, m, mask).
            List<Move> Moves(int k, int m, int mask)
            {
                List<Move> moves = [];
                int trackedInBowl = System.Numerics.BitOperations.PopCount((uint)mask);
                int q = (n - k) - m - trackedInBowl; // gamle pulje-navne i skålen
                if (q < 0 || m > poolFuture[k]) return moves; // umulig tilstand

                bool kIsPool = bitOf[k] < 0;

                // Er k's eget navn i skålen?
                List<(Fraction p, bool ownIn)> cases = [];
                if (!kIsPool)
                    cases.Add((Fraction.One(), (mask >> bitOf[k] & 1) == 1));
                else
                {
                    int P = poolFuture[k];
                    if (m > 0) cases.Add((new Fraction(m, P), true));
                    if (P - m > 0) cases.Add((new Fraction(P - m, P), false));
                }

                foreach (var (pc, ownIn) in cases)
                {
                    int d = n - k - (ownIn ? 1 : 0); // antal navne k kan trække imellem
                    if (d == 0) continue;

                    // Hvis k's eget navn er et pulje-navn i skålen, bliver det nu et "gammelt" navn.
                    int mBase = (kIsPool && ownIn) ? m - 1 : m;

                    if (poolAllowed[k])
                    {
                        if (mBase > 0) // et fremtidigt pulje-navn (ikke k's eget)
                            moves.Add(new(pc * new Fraction(mBase, d), mBase - 1, mask, -1));
                        if (q > 0)     // et gammelt pulje-navn
                            moves.Add(new(pc * new Fraction(q, d), mBase, mask, -1));
                    }
                    for (int b = 0; b < s; b++)
                    {
                        int name = trackedList[b];
                        if (name == k || (mask >> b & 1) == 0 || information[k, name]) continue;
                        moves.Add(new(pc * new Fraction(1, d), mBase, mask & ~(1 << b), name));
                    }
                }
                return moves;
            }

            Fraction[,,] forward = new Fraction[n + 1, n + 1, maskCount];
            Fraction[,,] backward = new Fraction[n + 1, n + 1, maskCount];

            forward[0, poolFuture[0], fullMask] = Fraction.One();
            for (int k = 0; k < n; k++)
                for (int m = 0; m <= n; m++)
                    for (int mask = 0; mask < maskCount; mask++)
                    {
                        if (forward[k, m, mask] == 0) continue;
                        foreach (Move mv in Moves(k, m, mask))
                            forward[k + 1, mv.M, mv.Mask] += forward[k, m, mask] * mv.Prob;
                    }

            backward[n, 0, 0] = Fraction.One();
            for (int k = n - 1; k >= 0; k--)
                for (int m = 0; m <= n; m++)
                    for (int mask = 0; mask < maskCount; mask++)
                    {
                        Fraction total = Fraction.Zero();
                        foreach (Move mv in Moves(k, m, mask))
                            if (backward[k + 1, mv.M, mv.Mask] != 0)
                                total += mv.Prob * backward[k + 1, mv.M, mv.Mask];
                        backward[k, m, mask] = total;
                    }

            // i trækker det fulgte navn j.
            HashSet<int> wanted = [.. columns];
            for (int alpha = 0; alpha < n; alpha++)
                for (int m = 0; m <= n; m++)
                    for (int mask = 0; mask < maskCount; mask++)
                    {
                        if (forward[alpha, m, mask] == 0) continue;
                        foreach (Move mv in Moves(alpha, m, mask))
                            if (mv.Name >= 0 && wanted.Contains(mv.Name) && backward[alpha + 1, mv.M, mv.Mask] != 0)
                                Fractions[alpha, mv.Name] += forward[alpha, m, mask] * mv.Prob * backward[alpha + 1, mv.M, mv.Mask];
                    }

            return backward[0, poolFuture[0], fullMask];
        }
    }
}