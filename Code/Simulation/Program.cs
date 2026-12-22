using System.Runtime.CompilerServices;
using Common;

internal class Program
{
    static void Main(string[] args)
    {
        Console.WriteLine("----- Simulation of the secret santa problem -----");

        int participants = (int)MyToolBox.GetNumber("Input: number of players: ", (n) => n > 0);
        long simulations = MyToolBox.GetNumber("Input: number of simulations to run: ", (n) => n > 0);
        int steps = (int)MyToolBox.GetNumber("Input: steps per writing cycle: ", (n) => n > 0);
        bool retryOnFail = MyToolBox.GetBool("Input: don't count fails: ");
        bool[,] information = new bool[participants, participants];
        if (retryOnFail)
        {
            (int alpha, int beta)? pos = MyToolBox.GetPos("Please enter any pairs where alpha did NOT draw beta, format \"alpha,beta\" (Leave empty to break): ", (alpha, beta) => alpha != beta && alpha < information.GetLength(0) && beta < information.GetLength(1) && alpha >= 0 && beta >= 0);
            while (pos != null)
            {
                information[pos.Value.alpha, pos.Value.beta] = true;
                pos = MyToolBox.GetPos("Please enter more pairs (Leave empty to break): ", (alpha, beta) => alpha != beta && alpha < information.GetLength(0) && beta < information.GetLength(1) && alpha >= 0 && beta >= 0 && !information[alpha, beta]);
            }
        }

        Console.WriteLine(new Simulation(participants, simulations, steps, retryOnFail, information));
    }

    public class Simulation(int participants, long simulations, int steps, bool retryOnFail, bool[,] information) : ProbabilityDistribution(participants)
    {
        private long Sims = simulations;
        private readonly int Steps = steps;
        private readonly bool RetryOnFail = retryOnFail;
        private readonly bool[,] Information = information;

        private enum SimResult
        {
            Succes,
            Failure,
            Invalid,
        }

        protected override void Calculate()
        {
            int threadCount = Environment.ProcessorCount;

            long[,] counter = new long[Participants, Participants];
            long sim = 0;
            long fails = 0;

            // This doesn't really optimise anyhing since if RetryOnFail is false, Sim() can never output false anyways,
            // It does still reduce many if statements into just one.
            // But I mean, it' kinda cool to use the Action delegate soooo I'm gonna...
            Action<Random, int[], int[], long[,]> runSim = RetryOnFail
            ? (rnd, res, players, localResults) =>
            {
                switch (Sim(Participants, rnd, res, players))
                {
                    case SimResult.Succes:
                        for (int i = 0; i < Participants; i++)
                            localResults[i, res[i]]++;
                        break;
                    case SimResult.Failure:
                        localResults[Participants - 1, Participants - 1]++;
                        fails++;
                        break;
                    case SimResult.Invalid:
                        localResults[Participants - 1, Participants - 1]++;
                        break;
                }
            }
            : (rnd, res, players, localResults) =>
            {
                Sim(Participants, rnd, res, players);
                for (int i = 0; i < Participants; i++)
                    localResults[i, res[i]]++;
            };

            while (sim < Sims)
            {
                long[,] batchResults = new long[Participants, Participants];

                Parallel.For(0, threadCount, threadIndex =>
                {
                    Random rnd = new(Guid.NewGuid().GetHashCode());
                    int[] res = new int[Participants];
                    int[] players = new int[Participants];
                    long[,] localResults = new long[Participants, Participants];

                    int batchSize = Steps / threadCount;
                    if (threadIndex == threadCount - 1)
                        batchSize += Steps % threadCount;

                    for (int step = 0; step < batchSize; step++)
                        runSim(rnd, res, players, localResults);

                    // Merge results
                    lock (batchResults)
                    {
                        for (int i = 0; i < Participants; i++)
                            for (int j = 0; j < Participants; j++)
                                batchResults[i, j] += localResults[i, j];
                    }
                });

                // Accumulate batch results
                for (int i = 0; i < Participants; i++)
                    for (int j = 0; j < Participants; j++)
                        counter[i, j] += batchResults[i, j];

                // Due to the discrete nature of taking steps,
                // it means if the num of sim is not divis by step size,
                // it will overshoot slightly,
                // but I honestly can't be bothered to fix it :P
                sim += Steps;
                PrintStep(sim, counter, Participants);
            }

            if (RetryOnFail)
            {
                for (int i = 0; i < Participants; i++)
                    for (int j = 0; j < Participants; j++)
                        Fractions[i, j] = new(counter[i, j], Sims - counter[Participants - 1, Participants - 1]);
                Fractions[Participants - 1, Participants - 1] = Fraction.Zero();
                Check();
                Fractions[Participants - 1, Participants - 1] = new(fails, Sims - counter[Participants - 1, Participants - 1]);
            }
            else
            {
                for (int i = 0; i < Participants; i++)
                    for (int j = 0; j < Participants; j++)
                        Fractions[i, j] = new(counter[i, j], Sims);
                Check();
            }
            Console.Clear();
        }

        [MethodImpl(MethodImplOptions.AggressiveInlining)]
        SimResult Sim(int size, Random rnd, int[] res, int[] players)
        {
            for (int i = 0; i < size; i++)
                players[i] = i;

            int remaining = size;

            while (remaining > 0)
            {
                // If last player only can pick it self, fail.
                if (remaining == 1 && players[0] == size - 1)
                {
                    if (RetryOnFail)
                        return SimResult.Failure;
                    else
                    {
                        res[--size] = size;
                        break;
                    }
                }

                // Index in player Array
                int select = rnd.Next(0, remaining);
                // Selected player
                int player = players[select];
                // The picker
                int position = size - remaining;

                // If picker is picked, try again
                while (player == position)
                {
                    select = rnd.Next(0, remaining);
                    player = players[select];
                }

                if (RetryOnFail && Information[position, player])
                    return SimResult.Invalid;
                res[position] = player;

                // Remove player by swapping with last element
                players[select] = players[remaining - 1];
                remaining--;
            }

            return SimResult.Succes;
        }

        static void PrintStep(long sim, long[,] result, int size)
        {
            Console.Clear();
            Console.WriteLine(sim + " simulations run");

            int[] colWidths = new int[size];
            for (int col = 0; col < size; col++)
            {
                int max = 0;
                for (int row = 0; row < size; row++)
                {
                    int len = result[row, col].ToString().Length;
                    if (len > max)
                        max = len;
                }
                colWidths[col] = max;
            }

            for (int row = 0; row < size; row++)
            {
                for (int col = 0; col < size; col++)
                {
                    Console.Write(result[row, col].ToString().PadLeft(colWidths[col]));
                    if (col < size - 1)
                        Console.Write("; ");
                }
                Console.WriteLine();
            }
        }
    }
}